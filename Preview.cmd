@echo off
chcp 65001 >nul
py -3 -X utf8 "%~dp0tools\preview.py"
if errorlevel 1 pause
