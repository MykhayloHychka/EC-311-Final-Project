@echo off
setlocal
pushd "%~dp0"
echo Plug in the Nexys A7 (PROG/UART port, power ON) and program it first.
echo.
"%~dp0.runtime\python.exe" -X utf8 "%~dp0tools\link_check.py"
echo.
set /p BOARDPORT=Enter the board COM port (e.g. COM5), or press Enter to quit: 
if "%BOARDPORT%"=="" goto done
echo.
"%~dp0.runtime\python.exe" -X utf8 "%~dp0tools\link_check.py" --port %BOARDPORT%
:done
popd
pause
endlocal
