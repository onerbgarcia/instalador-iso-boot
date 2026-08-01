@echo off
REM ============================================================================
REM  Onerb Labs - bootstrap.cmd
REM  Disparado via RunOnce (HKLM...\CurrentVersion\RunOnce\OnerbBootstrap) apos o
REM  primeiro logon completo do usuario "breno" (ver autounattend.xml). Uma falha
REM  aqui NUNCA afeta a instalacao do Windows, que ja estava concluida antes disso.
REM
REM  O que faz:
REM    1. Garante que esta rodando elevado (pede UAC se necessario - nunca
REM       silenciosamente, o usuario ve e aprova o prompt).
REM    2. Garante a estrutura de pastas de log/estado.
REM    3. Chama post-install.ps1 -Profile safe (perfil padrao seguro).
REM
REM  Para escolher outro perfil, execute manualmente depois:
REM    powershell -NoProfile -ExecutionPolicy Bypass -File C:\OnerbSetup\scripts\post-install.ps1 -Profile developer
REM ============================================================================
setlocal EnableExtensions

set "ONERB_ROOT=C:\OnerbSetup"
set "ONERB_SCRIPTS=%ONERB_ROOT%\scripts"
set "ONERB_LOGS=%ONERB_ROOT%\Logs"

if not exist "%ONERB_LOGS%" mkdir "%ONERB_LOGS%" >nul 2>&1

REM --- Checagem de elevacao (sem alterar ExecutionPolicy global) ---
net session >nul 2>&1
if %errorlevel% NEQ 0 (
    echo [Onerb] Solicitando elevacao via UAC...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b 0
)

if not exist "%ONERB_SCRIPTS%\post-install.ps1" (
    echo [Onerb] AVISO: %ONERB_SCRIPTS%\post-install.ps1 nao encontrado. >> "%ONERB_LOGS%\bootstrap.log"
    echo [Onerb] O kit OnerbSetup nao foi copiado corretamente da midia de instalacao.
    echo [Onerb] Copie manualmente a pasta do repositorio para C:\OnerbSetup e rode:
    echo         powershell -NoProfile -ExecutionPolicy Bypass -File C:\OnerbSetup\scripts\post-install.ps1 -Profile safe
    pause
    exit /b 1
)

echo [Onerb] Executando post-install.ps1 -Profile safe ...
powershell -NoProfile -ExecutionPolicy Bypass -File "%ONERB_SCRIPTS%\post-install.ps1" -Profile safe
set "ONERB_EXIT=%errorlevel%"

echo.
echo [Onerb] post-install.ps1 finalizado com codigo %ONERB_EXIT%.
echo [Onerb] Logs completos em %ONERB_LOGS%
pause

endlocal
exit /b %ONERB_EXIT%
