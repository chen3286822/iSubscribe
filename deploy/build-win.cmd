@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul

set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"
for %%I in ("%SCRIPT_DIR%\..") do set "ROOT_DIR=%%~fI"
for %%D in (A B C D E F G H I J K L M N O P Q R S T U V W X Y Z) do (
  if /I "!ROOT_DIR:~0,1!"=="%%D" set "ROOT_DIR=%%D!ROOT_DIR:~1!"
)
set "APP_DIR=%ROOT_DIR%\app"
set "UI_SCRIPT=%SCRIPT_DIR%\scripts\build-win-ui.ps1"

set "NO_PAUSE=0"
set "LAUNCH_UI=0"
set "FORCE_CLI=0"
set "FAST_MODE=0"
set "VERBOSE_FLAG="
set "BUILD_MODE=release"
set "OUT_CONFIG=Release"
set "EXIT_CODE=0"

if "%~1"=="" (
  set "LAUNCH_UI=1"
  goto :dispatch_ui
)

:parse_args
if "%~1"=="" goto :after_args
if /I "%~1"=="--ui" (
  set "LAUNCH_UI=1"
  goto :next_arg
)
if /I "%~1"=="--cli" (
  set "FORCE_CLI=1"
  goto :next_arg
)
if /I "%~1"=="--no-pause" (
  set "NO_PAUSE=1"
  goto :next_arg
)
if /I "%~1"=="--fast" (
  set "FAST_MODE=1"
  goto :next_arg
)
if /I "%~1"=="--verbose" (
  set "VERBOSE_FLAG=-v"
  goto :next_arg
)
if /I "%~1"=="-v" (
  set "VERBOSE_FLAG=-v"
  goto :next_arg
)
if /I "%~1"=="--release" (
  set "BUILD_MODE=release"
  set "OUT_CONFIG=Release"
  goto :next_arg
)
if /I "%~1"=="--debug" (
  set "BUILD_MODE=debug"
  set "OUT_CONFIG=Debug"
  goto :next_arg
)
if /I "%~1"=="--profile" (
  set "BUILD_MODE=profile"
  set "OUT_CONFIG=Profile"
  goto :next_arg
)
if /I "%~1"=="--help" goto :show_help
if /I "%~1"=="-h" goto :show_help
if "%~1"=="/?" goto :show_help

echo [ERROR] Unknown option: %~1
echo Run "deploy\build-win.cmd --help" for usage.
set "EXIT_CODE=1"
goto :end

:next_arg
shift
goto :parse_args

:after_args
if "%LAUNCH_UI%"=="1" if "%FORCE_CLI%"=="0" goto :dispatch_ui
goto :run_cli

:show_help
echo Usage: deploy\build-win.cmd [options]
echo   (no arguments)   Launch Windows GUI build tool
echo   --ui             Launch Windows GUI build tool
echo   --cli            Run in CLI mode (default release if no mode given)
echo   --release        Build Windows Release package (default in CLI mode)
echo   --debug          Build Windows Debug package
echo   --profile        Build Windows Profile package
echo   --fast           Skip pub get, gen-l10n, and build_runner
echo   -v, --verbose    Show detailed CMake/MSBuild/Dart logs
echo   --no-pause       Do not pause on exit
exit /b 0

:dispatch_ui
if not exist "%UI_SCRIPT%" (
  echo [ERROR] GUI script not found: "%UI_SCRIPT%"
  set "EXIT_CODE=1"
  goto :end
)
start "" powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File "%UI_SCRIPT%"
exit /b 0

:run_cli
if not exist "%APP_DIR%\pubspec.yaml" (
  echo [ERROR] Could not find Flutter project at "%APP_DIR%".
  set "EXIT_CODE=1"
  goto :end
)

rem Configure pure-ASCII E:\Dev toolchain & temp paths if present (avoids non-ASCII user profile path issues)
if exist "E:\Dev\flutter\bin\flutter.bat" (
  set "FLUTTER_ROOT=E:\Dev\flutter"
  set "PATH=E:\Dev\flutter\bin;!PATH!"
)
if exist "E:\Dev\pub-cache" (
  set "PUB_CACHE=E:\Dev\pub-cache"
)
if not defined PUB_HOSTED_URL (
  if exist "E:\Dev\pub-cache\hosted\pub.flutter-io.cn" (
    set "PUB_HOSTED_URL=https://pub.flutter-io.cn"
  )
)
if not defined FLUTTER_STORAGE_BASE_URL (
  if defined PUB_HOSTED_URL (
    set "FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn"
  )
)
if exist "E:\Dev\tmp" (
  set "TEMP=E:\Dev\tmp"
  set "TMP=E:\Dev\tmp"
)

where flutter >nul 2>&1
if errorlevel 1 (
  echo [ERROR] "flutter" command not found. Please install Flutter SDK or add it to PATH.
  set "EXIT_CODE=1"
  goto :end
)

rem Check if isubscribe.exe is currently running and locking the output binary
tasklist /FI "IMAGENAME eq isubscribe.exe" 2>nul | find /I "isubscribe.exe" >nul
if not errorlevel 1 (
  echo [ERROR] isubscribe.exe is currently running. Please close it before rebuilding.
  set "EXIT_CODE=1"
  goto :end
)

pushd "%APP_DIR%"

if "%FAST_MODE%"=="1" (
  echo [FAST] Skipping pub get, gen-l10n, and build_runner...
  goto :step_build
)

echo [1/4] Resolving dependencies (offline-first)...
call flutter pub get --offline
if errorlevel 1 (
  echo [1/4] Offline cache miss, falling back to online flutter pub get...
  call flutter pub get
  if errorlevel 1 (
    set "EXIT_CODE=!errorlevel!"
    goto :fail
  )
)

echo [2/4] Generating localizations (flutter gen-l10n)...
call flutter gen-l10n
if errorlevel 1 (
  set "EXIT_CODE=!errorlevel!"
  goto :fail
)

echo [3/4] Running Drift codegen (build_runner)...
call dart run build_runner build --delete-conflicting-outputs
if errorlevel 1 (
  set "EXIT_CODE=!errorlevel!"
  goto :fail
)

:step_build
echo [4/4] Building Windows %OUT_CONFIG% executable...
call flutter build windows --%BUILD_MODE% --no-pub %VERBOSE_FLAG%
if errorlevel 1 (
  set "EXIT_CODE=!errorlevel!"
  goto :fail
)

popd
set "OUT_EXE=%APP_DIR%\build\windows\x64\runner\%OUT_CONFIG%\isubscribe.exe"
echo.
echo [SUCCESS] Windows %OUT_CONFIG% client built:
echo   %OUT_EXE%
set "EXIT_CODE=0"
goto :end

:fail
popd
echo.
echo [FAILED] Build failed with exit code %EXIT_CODE%.

:end
if "%NO_PAUSE%"=="0" pause
exit /b %EXIT_CODE%
