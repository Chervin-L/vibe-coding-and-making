@echo off
cd /d "%~dp0"
python -m streamlit run app.py --global.developmentMode false --server.address 127.0.0.1 --browser.gatherUsageStats false
if errorlevel 1 pause
