@echo off
call "%~dp0..\..\build\buildRelease.bat" server
exit /b %errorlevel%
