@echo off
setlocal
set "CONFIGURATION="
if not "%~2"=="" goto usage
if "%~1"=="" goto findMSBuild
if /i "%~1"=="client" set "CONFIGURATION=Retail"
if /i "%~1"=="server" set "CONFIGURATION=Retail Server"
if not defined CONFIGURATION goto usage

:findMSBuild
for /f "usebackq delims=" %%I in (`powershell.exe -NoProfile -Command "& (Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe') -latest -products '*' -version '[18.0,19.0)' -requires Microsoft.Component.MSBuild -property installationPath"`) do set "VS2026=%%I"
if not defined VS2026 (
  echo Visual Studio 2026 with MSBuild is required.
  exit /b 1
)
set "MSBUILD=%VS2026%\MSBuild\Current\Bin\amd64\MSBuild.exe"
set "SOLUTION=%~dp0..\Game.sln"
if defined CONFIGURATION goto buildSelected

call :build "Retail"
if errorlevel 1 exit /b %errorlevel%
set "CONFIGURATION=Retail Server"

:buildSelected
call :build "%CONFIGURATION%"
exit /b %errorlevel%

:build
"%MSBUILD%" "%SOLUTION%" -m -t:Build "-p:Configuration=%~1" -p:Platform=x64
exit /b %errorlevel%

:usage
echo Usage: %~nx0 [client^|server] 1>&2
exit /b 2
