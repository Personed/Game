@echo off
call "%~dp0..\..\build\buildRelease.bat" client
exit /b %errorlevel%
