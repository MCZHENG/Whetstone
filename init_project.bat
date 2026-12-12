@echo off
setlocal
cd /d "%~dp0"

echo [1/2] Generating platform folders with Flutter SDK...
flutter create --project-name whetstone --org com.whetstone .
if errorlevel 1 goto :fail

echo [2/2] Fetching dependencies...
flutter pub get
if errorlevel 1 goto :fail

echo.
echo DONE. Next steps:
echo   flutter devices
echo   flutter run
echo.
pause
exit /b 0

:fail
echo.
echo FAILED. Make sure Flutter SDK is installed and added to PATH.
pause
exit /b 1
