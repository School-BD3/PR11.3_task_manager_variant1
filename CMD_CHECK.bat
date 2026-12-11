@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo === Flutter doctor ===
flutter doctor
echo.
echo === Generate platform folders (if missing) ===
flutter create --platforms=android,windows .
if errorlevel 1 goto failed
echo.
echo === Pub get ===
flutter pub get
if errorlevel 1 goto failed
echo.
echo === Flutter analyze ===
flutter analyze
if errorlevel 1 goto failed
echo.
echo === Flutter tests ===
flutter test
if errorlevel 1 goto failed
echo.
echo All checks completed successfully.
pause
exit /b 0
:failed
echo.
echo A check failed. Copy the complete CMD output and send it here.
pause
exit /b 1
