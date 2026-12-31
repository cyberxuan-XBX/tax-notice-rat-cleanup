@echo off
rem Right-click -> Run as administrator. Copies the recognised items to a folder here. Changes nothing on the PC.
setlocal EnableExtensions DisableDelayedExpansion
rem A 32-bit program (some unzip tools and file managers) is shown SysWOW64 and the 32-bit registry instead of the
rem real ones, so things would be missed. For such a program, and only then, Windows maps Sysnative to the real System32.
rem Windows sets PROCESSOR_ARCHITEW6432 only for a 32-bit program. A folder that merely has this name is never used.
set "SYS=%SystemRoot%\System32"
if defined PROCESSOR_ARCHITEW6432 if /i "%PROCESSOR_ARCHITECTURE%"=="x86" set "SYS=%SystemRoot%\Sysnative"
for %%N in (backup_and_clean.ps1 common.ps1) do (
  if not exist "%~dp0%%N" goto :broken
  for %%F in ("%~dp0%%N") do if %%~zF LSS 1 goto :broken
)
"%SYS%\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0backup_and_clean.ps1"
set "RC=%errorlevel%"
pause
exit /b %RC%

:broken
echo NOT CHECKED, NOTHING CHANGED: a tool file is missing or empty. Extract the whole archive again.
pause
exit /b 1
