@echo off
title Gemma 4 E2B - MTP
cls

echo.
echo  ================================================================
echo   GEMMA 4 E2B  ^|  Multi-Token Prediction  ^|  GPU LiteRT
echo  ================================================================
echo.

cd /d "%~dp0"

:: ── 1. Windows 10/11 ? ───────────────────────────────────────────
for /f "tokens=*" %%v in ('powershell -NoProfile -command "(Get-WmiObject Win32_OperatingSystem).Version" 2^>nul') do set WIN_BUILD=%%v
for /f "tokens=1 delims=." %%a in ("%WIN_BUILD%") do set WIN_MAJOR=%%a
if "%WIN_MAJOR%" == "" (
    echo  [AVERTISSEMENT] Impossible de detecter la version Windows.
    goto skip_win_check
)
if %WIN_MAJOR% LSS 10 (
    echo  [ERREUR] Windows 10 ou 11 requis ^(Direct3D 12 / WebGPU^).
    echo  Votre version de Windows n'est pas supportee.
    pause
    exit /b 1
)
echo  [OK] Windows detecte ^(build %WIN_BUILD%^).
:skip_win_check

:: ── 2. Python 3.11+ disponible ? ────────────────────────────────
set PYTHON_OK=0
python --version >nul 2>&1
if %errorlevel% neq 0 (
    echo  [INFO] Python non detecte.
    goto check_python_done
)
for /f "tokens=2 delims= " %%v in ('python --version 2^>^&1') do set PY_VER=%%v
for /f "tokens=1,2 delims=." %%a in ("%PY_VER%") do (
    set PY_MAJOR=%%a
    set PY_MINOR=%%b
)
if %PY_MINOR% GEQ 11 (
    set PYTHON_OK=1
    echo  [OK] Python %PY_VER% detecte.
) else (
    echo  [INFO] Python %PY_VER% detecte mais trop ancien.
)
:check_python_done

:: ── 3. Python 3.11 absent ou trop vieux — installation auto ─────
if %PYTHON_OK% EQU 1 goto python_pret

echo.
echo  ----------------------------------------------------------------
echo   Installation de Python 3.11
echo  ----------------------------------------------------------------
echo.
echo  La dependance "tomllib" de litert-lm est integree nativement
echo  dans Python a partir de la version 3.11 uniquement.
echo  Les versions anterieures provoquent une erreur fatale.
echo.
echo  Python 3.11 sera ajoute au PATH de votre compte utilisateur.
echo  Aucun droit administrateur n'est necessaire.
echo.
echo  [1/2] Telechargement de Python 3.11.9 depuis python.org...
echo        Taille : environ 25 Mo - Patientez...
echo.
curl -L --progress-bar -o "%TEMP%\python311_installer.exe" "https://www.python.org/ftp/python/3.11.9/python-3.11.9-amd64.exe"
if %errorlevel% neq 0 (
    echo.
    echo  [ERREUR] Echec du telechargement de Python.
    echo  Telechargez manuellement : https://www.python.org/downloads/
    echo  Cochez "Add Python to PATH" lors de l'installation.
    pause
    exit /b 1
)
echo.
echo  [2/2] Installation de Python 3.11.9...
echo        Ajout au PATH utilisateur inclus.
echo        Cette etape peut prendre 1 a 2 minutes, patientez...
echo.
"%TEMP%\python311_installer.exe" /quiet InstallAllUsers=0 PrependPath=1 Include_pip=1 Include_launcher=1
if %errorlevel% neq 0 (
    echo  [ERREUR] Echec de l'installation de Python.
    pause
    exit /b 1
)
del "%TEMP%\python311_installer.exe" >nul 2>&1
for /f "tokens=2*" %%a in ('reg query "HKCU\Environment" /v PATH 2^>nul') do set "PATH=%%b;%PATH%"
echo  [OK] Python 3.11 installe et ajoute au PATH utilisateur.

:python_pret
echo  [OK] Python pret.
echo.

:: ── 4. litert-lm CLI disponible ? ───────────────────────────────
litert-lm --version >nul 2>&1
if %errorlevel% neq 0 (
    echo  ----------------------------------------------------------------
    echo   Installation de litert-lm CLI
    echo  ----------------------------------------------------------------
    echo.
    echo  litert-lm est l'outil de Google pour gerer et executer
    echo  les modeles LiteRT en local.
    echo.
    echo  Installation en cours, patientez...
    echo.
    pip install litert-lm
    if %errorlevel% neq 0 (
        echo.
        echo  [ERREUR] Echec de l'installation de litert-lm.
        pause
        exit /b 1
    )
    echo.
    echo  [OK] litert-lm CLI installe.
) else (
    echo  [OK] litert-lm CLI disponible.
)
echo.

:: ── 5. Modele Gemma 4 E2B ────────────────────────────────────────
litert-lm list 2>nul | findstr /i "gemma-4-E2B-it" >nul
if %errorlevel% neq 0 (
    echo  ----------------------------------------------------------------
    echo   Telechargement du modele Gemma 4 E2B
    echo  ----------------------------------------------------------------
    echo.
    echo  Le modele sera telecharge depuis Hugging Face et stocke dans :
    echo  %%USERPROFILE%%\.litert-lm\models\
    echo.
    echo  Taille : environ 2.4 Go
    echo  Ce telechargement n'a lieu qu'une seule fois.
    echo.
    echo  Telechargement en cours, patientez...
    echo.
    litert-lm import --from-huggingface-repo=litert-community/gemma-4-E2B-it-litert-lm gemma-4-E2B-it.litertlm
    if %errorlevel% neq 0 (
        echo.
        echo  [ERREUR] Echec du telechargement du modele.
        echo  Verifiez votre connexion internet et relancez.
        pause
        exit /b 1
    )
    echo.
    echo  [OK] Modele Gemma 4 E2B telecharge et pret.
) else (
    echo  [OK] Modele Gemma 4 E2B deja present.
)
echo.

:: ── 6. Venv ──────────────────────────────────────────────────────
if not exist "venv\Scripts\activate.bat" (
    echo  ----------------------------------------------------------------
    echo   Creation de l'environnement Python isole
    echo  ----------------------------------------------------------------
    echo.
    echo  Un environnement virtuel Python est cree dans le dossier
    echo  du projet pour eviter tout conflit avec votre Python principal.
    echo.
    echo  Creation en cours, patientez...
    echo.
    python -m venv venv
    echo  [OK] Environnement virtuel cree.
    echo.
)
call venv\Scripts\activate.bat
echo  [OK] Environnement virtuel actif.
echo.

:: ── 7. Dependances Python dans le venv ──────────────────────────
pip show litert-lm >nul 2>&1
if %errorlevel% neq 0 (
    echo  ----------------------------------------------------------------
    echo   Installation des dependances Python
    echo  ----------------------------------------------------------------
    echo.
    echo  Installation de litert-lm dans l'environnement isole...
    echo  Patientez...
    echo.
    pip install litert-lm
    if %errorlevel% neq 0 (
        echo.
        echo  [ERREUR] Echec de l'installation dans le venv.
        pause
        exit /b 1
    )
    echo.
    echo  [OK] Dependances installees.
) else (
    echo  [OK] Dependances Python deja installees.
)
echo.

:: ── 8. Chat ──────────────────────────────────────────────────────
echo  ================================================================
echo   Tout est pret ^! Demarrage du chat...
echo  ================================================================
echo.
venv\Scripts\python.exe launcher.py

echo.
pause