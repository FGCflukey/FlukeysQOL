@setlocal enableextensions
@cd /d "%~dp0"
@REM Starts Project Zomboid with the Capacity Limit Override loaded.
@REM Must sit in the Project Zomboid installation folder, next to ProjectZomboid64.exe and CapacityLimitOverride.jar.
@REM Steam must be running. To change how much RAM the game may use, edit -Xms (start) and -Xmx (maximum) on both java lines.
SET _JAVA_OPTIONS=-javaagent:CapacityLimitOverride.jar

SET PZ_CLASSPATH=./;projectzomboid.jar
".\jre64\bin\java.exe" -Djava.awt.headless=true --enable-native-access=ALL-UNNAMED --add-exports=java.base/jdk.internal.misc=ALL-UNNAMED -Dzomboid.steam=1 -Dzomboid.znetlog=1 -XX:-CreateCoredumpOnCrash -XX:-OmitStackTraceInFastThrow -XX:+UseZGC -Xms8192m -Xmx16384m -Djava.library.path=./win64/;./ -cp %PZ_CLASSPATH% zombie.gameStates.MainScreenState %1 %2

IF %ERRORLEVEL% NEQ 0 (
".\jre64\bin\java.exe" -Djava.awt.headless=true --enable-native-access=ALL-UNNAMED --add-exports=java.base/jdk.internal.misc=ALL-UNNAMED -Dzomboid.steam=1 -Dzomboid.znetlog=1 -XX:-CreateCoredumpOnCrash -XX:-OmitStackTraceInFastThrow -Xms8192m -Xmx16384m -Djava.library.path=./win64/;./ -cp %PZ_CLASSPATH% zombie.gameStates.MainScreenState %1 %2
)
