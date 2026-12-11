@echo off
setlocal
pushd "%~dp0"
"%~dp0.runtime\python.exe" -X utf8 "%~dp0tools\verify_portable.py"
set "verify_result=%ERRORLEVEL%"
popd
pause
exit /b %verify_result%
