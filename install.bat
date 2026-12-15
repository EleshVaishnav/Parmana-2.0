@echo off
setlocal enabledelayedexpansion
echo ^> Parmana 2.0 installer

:: Python check
where python >nul 2>&1
if errorlevel 1 (
    echo X python not found. Install Python 3.10-3.13 from python.org and retry.
    exit /b 1
)

for /f "tokens=2 delims=." %%a in ('python --version 2^>^&1') do set MINOR=%%a
if !MINOR! LSS 10 (
    echo X Python 3.10+ required.
    exit /b 1
)

:: Clone or update (skip if already inside repo)
if exist "main.py" if exist "requirements.txt" (
    echo ^> Running inside Parmana-2.0 directory.
) else if exist "Parmana-2.0" (
    echo ^> Directory exists - pulling latest...
    cd Parmana-2.0
    git pull -q
) else (
    echo ^> Cloning Parmana 2.0...
    git clone -q https://github.com/EleshVaishnav/Parmana-2.0.git
    cd Parmana-2.0
)

:: Virtual environment
if not exist ".venv" (
    echo ^> Creating virtual environment...
    python -m venv .venv
)

call .venv\Scripts\activate.bat
pip install --disable-pip-version-check --no-input --upgrade pip -q

:: Install dependencies
if "%~1"=="--full" (
    echo ^> Installing full dependencies...
    pip install --disable-pip-version-check --no-input -r requirements-full.txt -q
) else (
    echo ^> Installing core dependencies (fast setup)...
    pip install --disable-pip-version-check --no-input -r requirements.txt -q
)

:: .env setup
if not exist ".env" (
    if exist "env.example" (
        copy env.example .env >nul
    ) else if exist ".env.example" (
        copy .env.example .env >nul
    )
    echo ^> .env created - add your API keys (or run Ollama locally).
) else (
    echo ^> .env already exists - skipping.
)

echo.
echo Done. To start:
echo   cd Parmana-2.0 ^&^& .venv\Scripts\activate ^&^& python main.py
echo.
echo Optional full stack (ChromaDB vector memory, Telegram, extra cloud SDKs):
echo   pip install -r requirements-full.txt
