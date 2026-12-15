@echo off
rem Builds the KINETIC UE5 test project and starts it as a game window.
rem Usage:  build-and-play.bat          build, then play
rem         build-and-play.bat build    build only
rem If Unreal is not in the default folder, set UE_ROOT first, for example:
rem         set UE_ROOT=D:\Epic Games\UE_5.9
setlocal
if "%UE_ROOT%"=="" set "UE_ROOT=C:\Program Files\Epic Games\UE_5.9"
set "PROJ=%~dp0Kinetic.uproject"
if not exist "%UE_ROOT%\Engine\Build\BatchFiles\Build.bat" (
  echo Could not find Unreal 5.9 at "%UE_ROOT%".
  echo Set UE_ROOT to your UE_5.9 folder and run this again.
  exit /b 1
)
call "%UE_ROOT%\Engine\Build\BatchFiles\Build.bat" KineticEditor Win64 Development -Project="%PROJ%" -WaitMutex
if errorlevel 1 (
  echo.
  echo Build failed. Copy the error lines above and send them to Claude.
  exit /b 1
)
if /i "%~1"=="build" exit /b 0
echo Starting the game. The first start compiles shaders and can take a while.
start "" "%UE_ROOT%\Engine\Binaries\Win64\UnrealEditor.exe" "%PROJ%" -game -windowed -ResX=1600 -ResY=900 -log
