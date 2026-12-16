@echo off
cd /d "%~dp0"
node tools\demo.mjs
if errorlevel 1 pause
