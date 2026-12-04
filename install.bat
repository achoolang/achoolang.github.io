@echo off
setlocal EnableExtensions
title ACHOO installer

set "SOURCE=%~dp0"
set "TARGET=%LOCALAPPDATA%\ACHOO"
set "CLASSES=HKCU\Software\Classes"
set "PROGID=ACHOO.Program"

echo.
echo   ACHOO installer
echo   ---------------
echo.

if not exist "%TARGET%\achoo.py" goto install
choice /c RU /n /m "  ACHOO is already installed. Press R to reinstall or update, or U to uninstall: "
if errorlevel 2 goto uninstall

:install
if not exist "%SOURCE%achoo.py" goto missing_files
if not exist "%SOURCE%achoo-icon.ico" goto missing_files

call :find_python
if not defined PYTHON goto no_python

if not exist "%TARGET%" mkdir "%TARGET%"
copy /y "%SOURCE%achoo.py" "%TARGET%\achoo.py" >nul || goto copy_failed
copy /y "%SOURCE%achoo-icon.ico" "%TARGET%\achoo-icon.ico" >nul || goto copy_failed
> "%TARGET%\new.ach" (
    echo.
    echo sorry everyone
)
> "%TARGET%\achoo.cmd" echo @"%PYTHON%" "%%~dp0achoo.py" %%*

for %%E in (.ach .achoo) do (
    reg add "%CLASSES%\%%E" /ve /d "%PROGID%" /f >nul
    reg add "%CLASSES%\%%E" /v "PerceivedType" /d "text" /f >nul
)
reg add "%CLASSES%\.ach\ShellNew" /v "FileName" /d "%TARGET%\new.ach" /f >nul
reg add "%CLASSES%\%PROGID%" /ve /d "ACHOO Program" /f >nul
reg add "%CLASSES%\%PROGID%\DefaultIcon" /ve /d "\"%TARGET%\achoo-icon.ico\",0" /f >nul
reg add "%CLASSES%\%PROGID%\shell" /ve /d "open" /f >nul
reg add "%CLASSES%\%PROGID%\shell\open" /ve /d "Run with ACHOO" /f >nul
reg add "%CLASSES%\%PROGID%\shell\open" /v "Icon" /d "\"%TARGET%\achoo-icon.ico\"" /f >nul
reg add "%CLASSES%\%PROGID%\shell\open\command" /ve /d "\"%PYTHON%\" \"%TARGET%\achoo.py\" --pause-on-crash \"%%1\"" /f >nul
reg add "%CLASSES%\%PROGID%\shell\edit" /ve /d "Edit" /f >nul
reg add "%CLASSES%\%PROGID%\shell\edit\command" /ve /d "notepad.exe \"%%1\"" /f >nul

call :change_path add
call :refresh_icons

echo   ACHOO is installed. Bless you.
echo.
echo   Installed to:  %TARGET%
echo   Using Python:  %PYTHON%
echo.
echo   * Double-click any .ach file to run it
echo   * Right-click a .ach file, then Edit, to open it in Notepad
echo   * Right-click in a folder, then New, then ACHOO Program
echo   * In a NEW terminal window you can type:  achoo yourfile.ach
echo.
echo   If .ach files still open in another app, right-click one, choose
echo   Open with, then Choose another app, pick Run with ACHOO and tick Always.
echo   Updated achoo.py later? Run this installer again and press R.
goto finish

:uninstall
reg delete "%CLASSES%\%PROGID%" /f >nul 2>&1
for %%E in (.ach .achoo) do (
    reg query "%CLASSES%\%%E" /ve 2>nul | find "%PROGID%" >nul && reg delete "%CLASSES%\%%E" /f >nul 2>&1
)
call :change_path remove
rmdir /s /q "%TARGET%" 2>nul
call :refresh_icons
echo.
echo   ACHOO has been removed. Your .ach files were not touched.
echo   Sorry everyone.
goto finish

:missing_files
echo   achoo.py and achoo-icon.ico have to be in the same folder as this installer.
echo   If you opened it straight from the zip, extract the zip first.
goto finish

:copy_failed
echo   Couldn't copy ACHOO into %TARGET%.
echo   Close any ACHOO program that is still running and try again.
goto finish

:no_python
echo   Python 3.10 or newer wasn't found.
echo   Install it from python.org, tick "Add python.exe to PATH",
echo   then run this installer again.
goto finish

:find_python
set "PYTHON="
for /f "delims=" %%P in ('py -3 -c "import sys; print(sys.executable)" 2^>nul') do set "PYTHON=%%P"
if not defined PYTHON for /f "delims=" %%P in ('python -c "import sys; print(sys.executable)" 2^>nul') do set "PYTHON=%%P"
if not defined PYTHON exit /b
"%PYTHON%" -c "import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)" 2>nul || set "PYTHON="
exit /b

:change_path
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$folder = Join-Path $env:LOCALAPPDATA 'ACHOO';" ^
  "$key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true);" ^
  "$old = $key.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames);" ^
  "$parts = @($old -split ';' | Where-Object { $_ -and $_.TrimEnd('\') -ne $folder });" ^
  "if ('%~1' -eq 'add') { $parts += $folder };" ^
  "$key.SetValue('Path', ($parts -join ';'), [Microsoft.Win32.RegistryValueKind]::ExpandString);" ^
  "$key.Close();" ^
  "[Environment]::SetEnvironmentVariable('ACHOO_PATH_REFRESH', $null, 'User')"
exit /b

:refresh_icons
ie4uinit.exe -show >nul 2>&1
exit /b

:finish
echo.
pause
endlocal
