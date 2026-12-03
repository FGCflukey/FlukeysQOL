<#
    Flukey's PZ Server Manager (PowerShell edition)

    - Starts the Project Zomboid dedicated server (StartServer-Here.bat)
    - Broadcasts scheduled messages and restart countdowns over RCON
    - Performs clean scheduled restarts (RCON "quit", waits for save, then relaunch)
    - Restarts the server automatically if it crashes / closes

    RCON is spoken directly over TCP - no SourceRcon.exe, no SendKeys, no window focus.
    The RCON port and password are read from servertest.ini, so no password lives here.

    Usage:
        manage_server.cmd                   (double-click; shows the 15s start prompt)
        manage_server.ps1 -NoPrompt         (no prompt; for Task Scheduler / autostart)
        manage_server.ps1 -TestRcon         (send "players" over RCON and print the reply)
        manage_server.ps1 -Command "save"   (send any one RCON command and exit)
#>
[CmdletBinding()]
param(
    [switch]$NoPrompt,
    [switch]$TestRcon,
    [string]$Command
)

#region ===== SETTINGS - edit these =====================================================

# Folder containing StartServer-Here.bat
$ServerDir   = 'C:\GameServers\projectzomboid'
$LaunchBat   = 'StartServer-Here.bat'

# Server config (RCONPort / RCONPassword are read from here; announced IP is written here)
$ServerIni   = Join-Path $env:USERPROFILE 'Zomboid\Server\servertest.ini'

# Hours (24h, local time) the server restarts at
$RestartHours = @(0, 6, 12, 18)

# Countdown warnings: minutes-before-restart = message(s)
# (Plain hashtable on purpose: an [ordered] table indexed with a number returns the item
#  at that POSITION instead of the matching key, which scrambled the countdown.)
$RestartWarnings = @{
    60 = @(' ATTENTION SURVIVOR! SERVER RESTARTS IN 1 HOUR! ')
    30 = @(' ATTENTION SURVIVOR! SERVER RESTARTS IN 30 MINUTES! ')
    15 = @(' ATTENTION SURVIVOR! SERVER RESTARTS IN 15 MINUTES! ')
    10 = @(' ATTENTION SURVIVOR! SERVER RESTARTS IN 10 MINUTES! ')
    5  = @(' ALERT SURVIVOR! SERVER RESTARTS IN 5 MINUTES!! ')
    2  = @(' ALERT SURVIVOR! SERVER RESTARTS IN 2 MINUTES!! ',
           ' If You Are Reading This. You Should Be Disconnecting!! ')
    1  = @(' ALERT SURVIVOR! SERVER RESTARTS IN 1 MINUTE!! ',
           ' Why Are You Still Here? Go Away! We Need To Restart!! ')
}
$RestartNowMessage = ' SERVER RESTART IS IN PROGRESS!... We Will Be Right Back! '

# Sent once, this many minutes after the manager launches a fresh server
$WelcomeDelayMinutes = 10
$WelcomeMessages = @(
    " WELCOME TO FLUKEY'S PZ 42.20.x - 24/7 PRIVATE PVE SERVER !! ",
    ' Server Restarts Daily 6 AM/PM & 12 AM/PM! Eastern Standard Time. '
)

# Clock-time messages (24h "HH:mm", local time)
$ScheduledMessages = @(
    @{ Times = '03:05', '09:05', '15:05', '21:05'; Messages = @(
        " WELCOME TO FLUKEY'S 24/7 PRIVATE PVE SERVER !! ",
        ' Server Restarts at 6 AM/PM & 12 AM/PM! Eastern Standard Time. ',
        ' This Server Is Being Actively Managed. Happy Surviving! ') }
    @{ Times = '01:00', '13:00'; Messages = @(" Tip! Gotta Trait You Don't Want? Press F7 For Traits Respec ") }
    @{ Times = '02:00', '14:00'; Messages = @(' Tip! The Higher Your Mechanics = Higher Chance To Pick Locks Successfully ') }
    @{ Times = '04:00', '16:00'; Messages = @(' Tip! Be Sure To Search Recipes, There May Be Better Choices & Return. ') }
    @{ Times = '07:00', '19:00'; Messages = @(' Tip! Highly Advise Using Build Anything via Right Click or Icon. ') }
    @{ Times = '08:00', '20:00'; Messages = @(' Tip! If You Have A Pen Or Pencil, You Can Leave Marks On Your Map. ') }
    @{ Times = '10:00', '22:00'; Messages = @(' Tip! Update Your Journal Regularly! Keep It At Home In Case You Die! ') }
)

# How long to wait for the server to save and exit after "quit" before force-killing it
$ShutdownTimeoutSeconds = 180

# Seconds the "START Managing PZ Server?" prompt waits before starting automatically
$PromptTimeoutSeconds = 15

# Log folder (one file per month)
$LogDir = Join-Path $PSScriptRoot 'logs'

#endregion

#region ===== Logging ===================================================================

function Write-Log {
    param([string]$Message, [ValidateSet('INFO', 'WARN', 'ERROR')][string]$Level = 'INFO')
    $line = '{0} [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Level, $Message
    switch ($Level) {
        'WARN'  { Write-Host $line -ForegroundColor Yellow }
        'ERROR' { Write-Host $line -ForegroundColor Red }
        default { Write-Host $line }
    }
    try {
        if (-not (Test-Path $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }
        $file = Join-Path $LogDir ('manage_server_{0}.log' -f (Get-Date -Format 'yyyy-MM'))
        Add-Content -Path $file -Value $line -Encoding UTF8
    } catch { }
}

#endregion

#region ===== RCON (Source RCON protocol over TCP) ======================================

function Get-RconSettings {
    $port = 27015
    $password = $null
    foreach ($line in [IO.File]::ReadAllLines($ServerIni)) {
        if ($line -match '^RCONPort=(\d+)')     { $port = [int]$Matches[1] }
        if ($line -match '^RCONPassword=(.*)$') { $password = $Matches[1].Trim() }
    }
    if (-not $password) { throw "RCONPassword is empty in $ServerIni" }
    [pscustomobject]@{ Port = $port; Password = $password }
}

function Read-Exact([IO.Stream]$Stream, [int]$Count) {
    $buffer = New-Object byte[] $Count
    $offset = 0
    while ($offset -lt $Count) {
        $read = $Stream.Read($buffer, $offset, $Count - $offset)
        if ($read -le 0) { throw 'RCON connection closed by server' }
        $offset += $read
    }
    , $buffer
}

function Write-RconPacket([IO.Stream]$Stream, [int]$Id, [int]$Type, [string]$Body) {
    $bodyBytes = [Text.Encoding]::UTF8.GetBytes($Body)
    $size = 4 + 4 + $bodyBytes.Length + 2
    $packet = New-Object byte[] (4 + $size)
    [BitConverter]::GetBytes([int]$size).CopyTo($packet, 0)
    [BitConverter]::GetBytes([int]$Id).CopyTo($packet, 4)
    [BitConverter]::GetBytes([int]$Type).CopyTo($packet, 8)
    $bodyBytes.CopyTo($packet, 12)
    $Stream.Write($packet, 0, $packet.Length)
    $Stream.Flush()
}

function Read-RconPacket([IO.Stream]$Stream) {
    $size = [BitConverter]::ToInt32((Read-Exact $Stream 4), 0)
    if ($size -lt 10 -or $size -gt 1MB) { throw "Invalid RCON packet size: $size" }
    $data = Read-Exact $Stream $size
    [pscustomobject]@{
        Id   = [BitConverter]::ToInt32($data, 0)
        Type = [BitConverter]::ToInt32($data, 4)
        Body = [Text.Encoding]::UTF8.GetString($data, 8, $size - 10)
    }
}

function Send-RconCommand {
    param([Parameter(Mandatory)][string]$CommandText, [switch]$NoResponse)
    $settings = Get-RconSettings
    $client = New-Object Net.Sockets.TcpClient
    try {
        $connect = $client.BeginConnect('127.0.0.1', $settings.Port, $null, $null)
        if (-not $connect.AsyncWaitHandle.WaitOne(5000)) { throw "RCON connect timed out (port $($settings.Port))" }
        $client.EndConnect($connect)
        $client.ReceiveTimeout = 10000
        $client.SendTimeout = 10000
        $stream = $client.GetStream()

        # Authenticate (type 3). Server answers with type 2; id -1 means bad password.
        Write-RconPacket $stream 1 3 $settings.Password
        $auth = $null
        for ($i = 0; $i -lt 3 -and -not $auth; $i++) {
            $p = Read-RconPacket $stream
            if ($p.Type -eq 2) { $auth = $p }
        }
        if (-not $auth)        { throw 'No RCON auth response' }
        if ($auth.Id -eq -1)   { throw 'RCON authentication failed (check RCONPassword in servertest.ini)' }

        # Execute command (type 2)
        Write-RconPacket $stream 2 2 $CommandText
        if ($NoResponse) { return '' }
        (Read-RconPacket $stream).Body
    } finally {
        $client.Close()
    }
}

function Send-Alert([string]$Message) {
    $clean = $Message -replace '"', "'"
    try {
        Send-RconCommand "servermsg `"$clean`"" | Out-Null
        Write-Log "Sent: $($clean.Trim())"
        Start-Sleep -Seconds 2
        return $true
    } catch {
        Write-Log "Failed to send '$($clean.Trim())': $($_.Exception.Message)" 'WARN'
        return $false
    }
}

#endregion

#region ===== Process helpers ===========================================================

function Get-PZJavaProcess {
    Get-CimInstance Win32_Process -Filter "Name = 'java.exe'" |
        Where-Object { $_.CommandLine -like '*zombie.network.GameServer*' }
}

function Get-PZLauncherProcess {
    Get-CimInstance Win32_Process -Filter "Name = 'cmd.exe'" |
        Where-Object { $_.CommandLine -like "*$LaunchBat*" }
}

function Test-ServerRunning {
    [bool](Get-PZJavaProcess) -or [bool](Get-PZLauncherProcess)
}

function Stop-OtherManagers {
    # Close any older copy of this manager (and the old VBS manager) so alerts aren't doubled.
    $others = Get-CimInstance Win32_Process |
        Where-Object {
            $_.ProcessId -ne $PID -and (
                ($_.Name -in 'powershell.exe', 'pwsh.exe' -and $_.CommandLine -like '*manage_server.ps1*') -or
                ($_.Name -in 'wscript.exe', 'cscript.exe' -and $_.CommandLine -like '*manage_server.vbs*'))
        }
    foreach ($p in $others) {
        Write-Log "Stopping previous manager instance: $($p.Name) (PID $($p.ProcessId))"
        Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
    }
}

#endregion

#region ===== Server actions ============================================================

function Update-AnnouncedIP {
    try {
        $ip = (Invoke-RestMethod -Uri 'https://api.ipify.org' -TimeoutSec 10).ToString().Trim()
        if ($ip -notmatch '^\d{1,3}(\.\d{1,3}){3}$') { throw "Unexpected response: $ip" }

        $lines = [IO.File]::ReadAllLines($ServerIni)
        $changed = $false
        for ($i = 0; $i -lt $lines.Length; $i++) {
            if ($lines[$i] -like 'server_browser_announced_ip=*' -and $lines[$i] -ne "server_browser_announced_ip=$ip") {
                $lines[$i] = "server_browser_announced_ip=$ip"
                $changed = $true
            }
        }
        if ($changed) {
            [IO.File]::WriteAllLines($ServerIni, $lines, (New-Object Text.UTF8Encoding $false))
            Write-Log "Announced IP updated to $ip"
        } else {
            Write-Log "Announced IP unchanged ($ip)"
        }
    } catch {
        Write-Log "Could not update announced IP, keeping existing value: $($_.Exception.Message)" 'WARN'
    }
}

function Start-PZServer {
    Update-AnnouncedIP
    $bat = Join-Path $ServerDir $LaunchBat
    Write-Log "Launching $bat"
    Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', "`"$bat`"" -WorkingDirectory $ServerDir
}

function Restart-PZServer {
    Send-Alert $RestartNowMessage | Out-Null
    Write-Log 'Sending RCON quit'
    try { Send-RconCommand 'quit' -NoResponse | Out-Null }
    catch { Write-Log "RCON quit failed: $($_.Exception.Message)" 'WARN' }

    $deadline = (Get-Date).AddSeconds($ShutdownTimeoutSeconds)
    while ((Get-PZJavaProcess) -and (Get-Date) -lt $deadline) { Start-Sleep -Seconds 5 }

    $java = Get-PZJavaProcess
    if ($java) {
        Write-Log "Server did not exit within $ShutdownTimeoutSeconds s - force stopping PZ java" 'WARN'
        $java | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    } else {
        Write-Log 'Server shut down cleanly'
    }

    Start-Sleep -Seconds 5
    Get-PZLauncherProcess | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}

function Get-MinutesToRestart([datetime]$Now) {
    $nowMinute = $Now.Date.AddHours($Now.Hour).AddMinutes($Now.Minute)
    $best = [int]::MaxValue
    foreach ($h in $RestartHours) {
        $t = $nowMinute.Date.AddHours($h)
        if ($t -lt $nowMinute) { $t = $t.AddDays(1) }
        $mins = [int]($t - $nowMinute).TotalMinutes
        if ($mins -lt $best) { $best = $mins }
    }
    $best
}

#endregion

#region ===== Main loop =================================================================

function Invoke-ManageLoop([bool]$SendWelcome) {
    # Build "HH:mm" -> messages lookup
    $byTime = @{}
    foreach ($entry in $ScheduledMessages) {
        foreach ($t in $entry.Times) { $byTime[$t] = @($byTime[$t]) + $entry.Messages | Where-Object { $_ } }
    }

    $welcomeAt = if ($SendWelcome) { (Get-Date).AddMinutes($WelcomeDelayMinutes) } else { $null }
    $welcomeTries = 0
    $lastTick = ''

    while ($true) {
        if (-not (Test-ServerRunning)) {
            Write-Log 'Server is not running' 'WARN'
            return
        }

        $now = Get-Date
        $tick = $now.ToString('HH:mm')
        if ($tick -ne $lastTick) {
            $lastTick = $tick

            $minsToRestart = Get-MinutesToRestart $now
            $recentlyRestarted = $script:LastRestart -and ($now - $script:LastRestart).TotalMinutes -lt 5
            if ($minsToRestart -eq 0 -and -not $recentlyRestarted) {
                Write-Log "Scheduled restart ($tick)"
                $script:LastRestart = $now
                Restart-PZServer
                return
            }
            if ($RestartWarnings.Contains($minsToRestart)) {
                foreach ($m in $RestartWarnings[$minsToRestart]) { Send-Alert $m | Out-Null }
            }
            if ($byTime.ContainsKey($tick)) {
                foreach ($m in $byTime[$tick]) { Send-Alert $m | Out-Null }
            }

            if ($welcomeAt -and $now -ge $welcomeAt) {
                $ok = $true
                foreach ($m in $WelcomeMessages) { if (-not (Send-Alert $m)) { $ok = $false; break } }
                $welcomeTries++
                if ($ok -or $welcomeTries -ge 10) { $welcomeAt = $null }
            }
        }

        Start-Sleep -Seconds 2
    }
}

# --- One-shot RCON modes ---
if ($TestRcon -or $Command) {
    $cmdText = if ($Command) { $Command } else { 'players' }
    try {
        Send-RconCommand $cmdText
    } catch {
        Write-Host "RCON error: $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
    exit 0
}

# --- Manager mode ---
$Host.UI.RawUI.WindowTitle = 'PZ Server Manager'
Write-Log '===== PZ Server Manager started ====='
Stop-OtherManagers
$shell = New-Object -ComObject WScript.Shell

while ($true) {
    try {
        if (-not $NoPrompt) {
            # 6 = Yes, 7 = No, -1 = timed out (treated as Yes)
            $answer = $shell.Popup('START Managing PZ Server?', $PromptTimeoutSeconds, 'PZ Server Manager', 4 + 32)
            if ($answer -eq 7) {
                Write-Log 'User chose No - manager exiting'
                break
            }
        }

        $fresh = $false
        if (Test-ServerRunning) {
            Write-Log 'Server already running - managing existing instance'
        } else {
            Start-PZServer
            $fresh = $true
            Start-Sleep -Seconds 10
        }

        Invoke-ManageLoop $fresh
    } catch {
        Write-Log "Unexpected error: $($_.Exception.Message)" 'ERROR'
        Start-Sleep -Seconds 30
    }
}

#endregion
