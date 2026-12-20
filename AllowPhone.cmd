@echo off
setlocal
chcp 65001 >nul
pushd "%SystemRoot%\System32" || exit /b 1
powershell.exe -NoProfile -Command ^
  "$ErrorActionPreference = 'Stop';" ^
  "$python = py -3 -I -S -c 'import sys; print(sys.executable)';" ^
  "if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $python -PathType Leaf)) { throw 'Не найден Python 3.' };" ^
  "if (Get-NetFirewallRule -Name AxonPreview8080 -ErrorAction SilentlyContinue) { Write-Host 'Правило AxonPreview8080 уже существует.'; exit 0 };" ^
  "$user = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent());" ^
  "$admin = $user.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator);" ^
  "New-NetFirewallRule -Name AxonPreview8080 -DisplayName 'Axon Flutter Preview (private LAN)' -Action Allow -Direction Inbound -Program $python -Protocol TCP -LocalPort 8080 -Profile Private -RemoteAddress LocalSubnet -WhatIf:(-not $admin) | Out-Null;" ^
  "if (-not $admin) { Write-Host 'Изменений нет. Для разрешения доступа выбери «Запуск от имени администратора».'; exit 1 };" ^
  "Write-Host 'Готово. Обнови страницу Axon в Safari.'"
set "result=%errorlevel%"
popd
pause
exit /b %result%
