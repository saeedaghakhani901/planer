@echo off
setlocal
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter SDK not found. Install Flutter and add it to PATH.
  exit /b 1
)
if not exist android\app\src\main\AndroidManifest.xml (
  flutter create --platforms=android --org com.personal.planer .
  if errorlevel 1 exit /b 1
)
python scripts\configure_android.py
if errorlevel 1 exit /b 1
flutter pub get
if errorlevel 1 exit /b 1
flutter build apk --release
if errorlevel 1 exit /b 1
echo.
echo APK created at build\app\outputs\flutter-apk\app-release.apk
