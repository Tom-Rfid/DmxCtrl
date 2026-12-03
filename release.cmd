@echo off
rem release.cmd - publishes a DmxController version. See docs\RELEASE.md.
rem   release.cmd 2.0.1                   via GitHub (tag + workflow)
rem   release.cmd 2.0.1 -Local            build installer + zip in dist\
rem   release.cmd 2.0.1 -Local -Upload    ... and publish them with gh
if "%~1"=="" (
  echo Usage: release.cmd ^<version^> [-Local] [-Upload] [-SkipTests]
  echo Exemple : release.cmd 2.0.1
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0release.ps1" %*
set RC=%ERRORLEVEL%
pause
exit /b %RC%
