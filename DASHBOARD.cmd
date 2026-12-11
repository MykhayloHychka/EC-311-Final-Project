@echo off
setlocal
title Insulin model bench
pushd "%~dp0"
echo Starting the validation dashboard. Your browser will open.
echo Keep this window open while you use it. Close it to stop the dashboard.
echo.
"%~dp0.runtime\python.exe" -X utf8 "%~dp0tools\dashboard_server.py" %*
if errorlevel 1 pause
popd
endlocal
