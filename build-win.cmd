@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul

set "NO_PAUSE=0"
if /I "%~1"=="--no-pause" set "NO_PAUSE=1"

set "ROOT_DIR=%~dp0"
if "%ROOT_DIR:~-1%"=="\" set "ROOT_DIR=%ROOT_DIR:~0,-1%"
set "APP_DIR=%ROOT_DIR%\app"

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

echo [4/4] Building Windows Release executable...
call flutter build windows --release --no-pub
if errorlevel 1 (
  set "EXIT_CODE=!errorlevel!"
  goto :fail
)

popd
set "OUT_EXE=%APP_DIR%\build\windows\x64\runner\Release\isubscribe.exe"
echo.
echo [SUCCESS] Windows Release client built:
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
