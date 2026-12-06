@echo off
chcp 65001 >nul
setlocal
rem ============================================================
rem  PROVA IL VIEWER SUL QUEST SENZA CARICARLO SU GITHUB
rem  1. Collega il Quest al PC con il cavo USB (modalita' sviluppatore attiva)
rem  2. Doppio clic su questo file
rem  3. Nel browser del Quest apri:  http://localhost:8765
rem  Ogni volta che modifichi index.html basta ricaricare la pagina sul Quest.
rem  Per fermare tutto chiudi questa finestra.
rem  Il file funziona da qualunque cartella del progetto: trova da solo index.html e adb.
rem ============================================================
set PORT=8765

rem --- cartella del progetto: si risale dalle cartelle finche' non si trova index.html ---
set "ROOT=%~dp0"
:findroot
if exist "%ROOT%index.html" goto rootok
for %%P in ("%ROOT%..") do set "UP=%%~fP"
if not "%UP:~-1%"=="\" set "UP=%UP%\"
if /i "%UP%"=="%ROOT%" (
  echo Non trovo index.html del viewer: metti questo file dentro la cartella del progetto.
  pause
  exit /b 1
)
set "ROOT=%UP%"
goto findroot
:rootok

rem --- cerca adb (Android Platform-Tools o Meta Quest Developer Hub) ---
set "ADB="
for %%A in (adb.exe) do if not "%%~$PATH:A"=="" set "ADB=%%~$PATH:A"
if not defined ADB if exist "%~dp0platform-tools\adb.exe" set "ADB=%~dp0platform-tools\adb.exe"
if not defined ADB if exist "%~dp0adb.exe" set "ADB=%~dp0adb.exe"
if not defined ADB if exist "%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" set "ADB=%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe"
if not defined ADB if exist "%ProgramFiles%\Meta Quest Developer Hub\resources\bin\adb.exe" set "ADB=%ProgramFiles%\Meta Quest Developer Hub\resources\bin\adb.exe"
rem in qualunque sottocartella del progetto (es. TEST\platform-tools-latest-windows\platform-tools)
if not defined ADB for /f "delims=" %%F in ('dir /b /s "%ROOT%adb.exe" 2^>nul ^| findstr /v /i "\\node_modules\\"') do if not defined ADB set "ADB=%%F"
if not defined ADB (
  echo adb non trovato.
  echo Scarica "SDK Platform-Tools for Windows" da:
  echo   https://developer.android.com/tools/releases/platform-tools
  echo ed estrai lo zip in una qualsiasi cartella dentro il progetto:
  echo   %ROOT%
  echo poi riprova.
  pause
  exit /b 1
)

where npx >nul 2>nul
if errorlevel 1 (
  echo Node.js non e' installato. Scaricalo da https://nodejs.org ^(versione LTS^) e riprova.
  pause
  exit /b 1
)

rem --- il Quest e' collegato e ha dato il permesso? ---
call "%ADB%" start-server >nul 2>nul
set "STATE="
for /f "delims=" %%S in ('call "%ADB%" get-state 2^>^&1') do if not defined STATE set "STATE=%%S"
if /i not "%STATE%"=="device" (
  echo Il Quest non risulta collegato ^(adb dice: %STATE%^).
  echo  - collega il cavo USB e indossa il visore
  echo  - se compare "Consenti debug USB?" scegli "Consenti" ^(meglio anche "Consenti sempre"^)
  echo  - la modalita' sviluppatore si attiva dall'app Meta Horizon sul telefono
  echo poi riprova.
  pause
  exit /b 1
)

rem --- il Quest vede il server del PC come "localhost": cosi' il VR nel browser funziona ---
call "%ADB%" reverse tcp:%PORT% tcp:%PORT%
if errorlevel 1 (
  echo Collegamento della porta %PORT% non riuscito.
  pause
  exit /b 1
)

echo.
echo ============================================================
echo  Quest collegato.  (adb: %ADB%)
echo  Cartella del viewer: %ROOT%
echo  Nel browser del Quest apri:   http://localhost:%PORT%
echo  (per l'emulatore sul PC:      http://localhost:%PORT%/?emulate)
echo  Dopo ogni modifica ricarica la pagina sul Quest.
echo  Se stacchi il cavo, rilancia questo file.
echo  Per fermare il server chiudi questa finestra.
echo ============================================================
echo.
cd /d "%ROOT%"
rem -c-1 = niente cache: il Quest prende sempre l'ultima versione dei file
call npx --yes http-server@14.1.1 "%ROOT%." -p %PORT% -c-1 --silent
if errorlevel 1 (
  echo.
  echo Il server non e' partito. Forse la porta %PORT% e' gia' usata da un'altra finestra di questo file:
  echo chiudila e riprova.
  pause
)
