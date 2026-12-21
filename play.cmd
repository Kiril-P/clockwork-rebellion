@echo off
rem Double-click to playtest: copy to the game's root as play.cmd. Records the run (see addons/kit/README.md).
cd /d "%~dp0"
python addons\kit\cli\kit.py play %*
echo.
pause
