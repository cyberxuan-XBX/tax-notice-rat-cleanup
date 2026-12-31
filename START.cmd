@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Double-click this file. It asks for administrator rights, checks the PC, and changes nothing unless you type Y.
rem Chinese messages below are written as character codes so this file stays plain ASCII.
rem A 32-bit program (some unzip tools and file managers) is shown SysWOW64 and the 32-bit registry instead of the
rem real ones, so things would be missed. For such a program, and only then, Windows maps Sysnative to the real System32.
rem Windows sets PROCESSOR_ARCHITEW6432 only for a 32-bit program. A folder that merely has this name is never used.
set "SYS=%SystemRoot%\System32"
if defined PROCESSOR_ARCHITEW6432 if /i "%PROCESSOR_ARCHITECTURE%"=="x86" set "SYS=%SystemRoot%\Sysnative"
set "PS=%SYS%\WindowsPowerShell\v1.0\powershell.exe"
rem A missing or empty tool file would end without a word, which must never pass for a finished check.
for %%N in (start.ps1 check_readonly.ps1 backup_and_clean.ps1 common.ps1) do (
  if not exist "%~dp0advanced\%%N" goto :notextracted
  for %%F in ("%~dp0advanced\%%N") do if %%~zF LSS 1 goto :notextracted
)
"%SYS%\fltmc.exe" >nul 2>&1
if not errorlevel 1 goto :run
if /i "%~1"=="elevated" goto :noadmin
set "KIT_SELF=%~f0"
"%PS%" -NoProfile -Command "try { Start-Process -FilePath ($env:SystemRoot + '\System32\cmd.exe') -ArgumentList ('/d /s /c {0}{0}{1}{0} elevated{0}' -f [char]34, $env:KIT_SELF) -Verb RunAs -ErrorAction Stop } catch { exit 1 }"
if errorlevel 1 goto :noadmin
exit /b 0

:run
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0advanced\start.ps1"
set "RC=%errorlevel%"
if not "%RC%"=="0" pause
exit /b %RC%

:notextracted
"%PS%" -NoProfile -Command "Write-Host (-join [char[]](0x627E,0x4E0D,0x5230,0x5DE5,0x5177,0x6A94,0x6848,0x3002,0x8ACB,0x5148,0x628A,0x6574,0x500B,0x58D3,0x7E2E,0x6A94,0x89E3,0x58D3,0x7E2E,0xFF0C,0x518D,0x5230,0x89E3,0x958B,0x7684,0x8CC7,0x6599,0x593E,0x88E1,0x9EDE,0x5169,0x4E0B,0x0020,0x0053,0x0054,0x0041,0x0052,0x0054,0x002E,0x0063,0x006D,0x0064,0x3002)) -ForegroundColor Yellow"
pause
exit /b 1

:noadmin
"%PS%" -NoProfile -Command "Write-Host (-join [char[]](0x6C92,0x6709,0x53D6,0x5F97,0x7CFB,0x7D71,0x7BA1,0x7406,0x54E1,0x6B0A,0x9650,0xFF0C,0x4EC0,0x9EBC,0x90FD,0x6C92,0x505A,0x3002,0x8ACB,0x518D,0x9EDE,0x5169,0x4E0B,0x0020,0x0053,0x0054,0x0041,0x0052,0x0054,0x002E,0x0063,0x006D,0x0064,0xFF0C,0x8DF3,0x51FA,0x8A62,0x554F,0x6642,0x6309,0xFF08,0x662F,0xFF09,0x3002)) -ForegroundColor Yellow"
pause
exit /b 1
