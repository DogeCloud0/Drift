@echo off
setlocal
cd /d "%~dp0"
set PYTHONUTF8=1
if not exist ".venv\Scripts\python.exe" (
 py -3.12 -m venv .venv
 if errorlevel 1 goto fail
)
if not exist ".venv\ready" (
 .venv\Scripts\python.exe -m pip install -r requirements.txt
 if errorlevel 1 goto fail
 echo OK>.venv\ready
)
.venv\Scripts\python.exe drift.py
if errorlevel 1 goto fail
exit /b 0
:fail
echo Check the error above. Install Python 3.12 with the Python launcher and Tk support.
pause
exit /b 1
