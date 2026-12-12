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

# Skip a scheduled restart (and its countdown warnings) if the server started less than
# this many minutes before it - e.g. it crashed and was relaunched just before restart time.
$RestartGraceMinutes = 20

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
    " WELCOME TO FLUKEY'S 24/7 PRIVATE PVE SERVER !! ",
    ' Server Restarts Daily 6 AM/PM & 12 AM/PM! Eastern Standard Time. '
)

# Clock-time messages (24h "HH:mm", local time)
$ScheduledMessages = @(
    @{ Times = '03:05', '09:05', '15:05', '21:05'; Messages = @(
        " WELCOME TO FLUKEY'S 24/7 PRIVATE PVE SERVER !! ",
        ' Server Restarts at 6 AM/PM & 12 AM/PM! Eastern Standard Time. ',
        ' This Server Is Being Actively Managed. F9 For Rules & News! ') }
)

# Times (24h "HH:mm") when ONE random tip from $Tips is broadcast
$TipTimes = @('01:00', '02:00', '04:00', '07:00', '08:00', '10:00',
              '13:00', '14:00', '16:00', '19:00', '20:00', '22:00')

# Tip pool - add or remove lines freely. Tips are shuffled and every tip is shown
# once before any repeats. (Restart the manager after editing.)
$Tips = @(
    " Tip! Gotta Trait You Don't Want? Press F7 For Traits Respec. "
    ' Tip! The Higher Your Mechanics = Higher Chance To Pick Locks Successfully '
    ' Tip! Be Sure To Search Recipes, There May Be Better Choices & Return. '
    ' Tip! Highly Advise Using Build Anything via Right Click or Icon. '
    ' Tip! Want Latest News or Check Rules Again? Press F9. '
    " Tip! Our Map Offers Navigation? Next Trip Use It! Don't Get Lost! "
    ' Tip! Levelling Up Slowly? Take Visual Learner Next Time - Reading = XP '
    ' Tip! No Luck Looting Ammo? Well, Convert Your Unused-Unneeded Ammo! '
    ' Tip! Did You Know You Can Make Cars, Paint Them & Even Vinyl Wrap Them? '
    ' Tip! FLuKeez Repair Kits Restore To 100% & Can Be Used On Any Vehicle! '
    ' Tip! If You Have A Pen Or Pencil, You Can Leave Marks On Your Map. '
    ' Tip! Be Sure To Claim Your Vehicles To Protect, Track Or Share Them! '
    ' Tip! You Can Fill Torches & Propane Tanks at Powered Gas Pumps! '
    ' Tip! Make Sure To Search Wallets For Cash & Credit Cards! Use ATMs! '
    ' Tip! Save Money & Right Click Vending Machines For Emergency Vendor. '
    ' Tip! Update Your Journal Regularly! Keep It At Home In Case You Die! '
)

# Pause after each broadcast message so back-to-back alerts don't pile up on screen
$AlertSpacingSeconds = 5

# How long to wait for the server to save and exit after "quit" before force-killing it
$ShutdownTimeoutSeconds = 180

# Keep Windows Update "active hours" rolling around the current time so Windows never
# auto-restarts the PC for updates while the server runs. Needs admin (one UAC prompt at launch).
$ManageActiveHours = $true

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
        Start-Sleep -Seconds $AlertSpacingSeconds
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

function Get-ServerStartTime {
    # Earliest start time of the PZ launcher window / java process (works for manual starts too)
    $procs = @(@(Get-PZLauncherProcess) + @(Get-PZJavaProcess) | Where-Object { $_ })
    if ($procs.Count -eq 0) { return $null }
    ($procs | Sort-Object CreationDate | Select-Object -First 1).CreationDate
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

function Test-IsAdmin {
    ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Update-ActiveHours {
    # Window = 6 hours ago .. 12 hours from now (18 h is the Windows maximum).
    # Refreshed every hour, so "now" is always inside it.
    if (-not $ManageActiveHours -or -not $script:IsAdmin) { return }
    $hour  = (Get-Date).Hour
    $start = ($hour + 18) % 24
    $end   = ($hour + 12) % 24
    $key   = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
    try {
        $current = Get-ItemProperty -Path $key -ErrorAction Stop
        if ($current.ActiveHoursStart -eq $start -and $current.ActiveHoursEnd -eq $end) { return }
        Set-ItemProperty -Path $key -Name 'ActiveHoursStart' -Value $start -Type DWord -ErrorAction Stop
        Set-ItemProperty -Path $key -Name 'ActiveHoursEnd'   -Value $end   -Type DWord -ErrorAction Stop
        Write-Log ('Windows active hours set to {0:00}:00 - {1:00}:00' -f $start, $end)
    } catch {
        Write-Log "Could not update Windows active hours: $($_.Exception.Message)" 'WARN'
    }
}

function Get-NextTip {
    # "Shuffle bag": deal tips in random order; reshuffle once all have been used.
    $pool = @($Tips | Where-Object { $_ -and $_.Trim() })
    if ($pool.Count -eq 0) { return $null }
    if (-not $script:TipQueue -or $script:TipQueue.Count -eq 0) {
        $shuffled = @($pool | Get-Random -Count $pool.Count)
        # Avoid the same tip twice in a row across a reshuffle
        if ($shuffled.Count -gt 1 -and $shuffled[0] -eq $script:LastTip) {
            $shuffled = @($shuffled[1..($shuffled.Count - 1)]) + $shuffled[0]
        }
        $script:TipQueue = New-Object System.Collections.Queue (, $shuffled)
    }
    $script:LastTip = $script:TipQueue.Dequeue()
    $script:LastTip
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
            if ($now.Minute -eq 0) { Update-ActiveHours }

            $minsToRestart = Get-MinutesToRestart $now
            $recentlyRestarted = $script:LastRestart -and ($now - $script:LastRestart).TotalMinutes -lt 5

            # Is the upcoming restart too soon after the server started? Then skip it.
            $skipRestart = $false
            $startedAt = Get-ServerStartTime
            if ($startedAt) {
                $restartAt = $now.Date.AddHours($now.Hour).AddMinutes($now.Minute + $minsToRestart)
                $skipRestart = ($restartAt - $startedAt).TotalMinutes -lt $RestartGraceMinutes
            }

            if ($minsToRestart -eq 0 -and -not $recentlyRestarted) {
                if ($skipRestart) {
                    Write-Log ("Skipping scheduled restart ($tick) - server only started at {0:HH:mm}" -f $startedAt)
                } else {
                    Write-Log "Scheduled restart ($tick)"
                    $script:LastRestart = $now
                    Restart-PZServer
                    return
                }
            }
            if (-not $skipRestart -and $RestartWarnings.Contains($minsToRestart)) {
                foreach ($m in $RestartWarnings[$minsToRestart]) { Send-Alert $m | Out-Null }
            }
            if ($byTime.ContainsKey($tick)) {
                foreach ($m in $byTime[$tick]) { Send-Alert $m | Out-Null }
            }
            if ($TipTimes -contains $tick) {
                $tip = Get-NextTip
                if ($tip) { Send-Alert $tip | Out-Null }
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
$script:IsAdmin = Test-IsAdmin

# Relaunch as administrator (one UAC prompt) so active hours can be managed.
if ($ManageActiveHours -and -not $script:IsAdmin) {
    $relaunchArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    if ($NoPrompt) { $relaunchArgs += '-NoPrompt' }
    try {
        Start-Process -FilePath 'powershell.exe' -ArgumentList $relaunchArgs -Verb RunAs -ErrorAction Stop
        exit 0
    } catch {
        Write-Log 'Admin prompt declined - running without Windows active-hours management' 'WARN'
    }
}

$Host.UI.RawUI.WindowTitle = 'PZ Server Manager'
Write-Log ('===== PZ Server Manager started{0} =====' -f $(if ($script:IsAdmin) { ' (admin)' } else { '' }))
Stop-OtherManagers
Update-ActiveHours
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
