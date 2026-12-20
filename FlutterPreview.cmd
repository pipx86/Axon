@echo off
setlocal
chcp 65001 >nul
set "PATH=%PATH%;%USERPROFILE%\develop\flutter\bin"
pushd "%~dp0app" || goto failed
call flutter pub get
if errorlevel 1 goto build_failed
call flutter build web --no-web-resources-cdn
if errorlevel 1 goto build_failed
popd
py -3 -X utf8 "%~dp0tools\preview.py" --flutter
if errorlevel 1 goto failed
exit /b 0

:build_failed
popd
echo Сборка не завершена. Сервер не запущен.
:failed
pause
exit /b 1
