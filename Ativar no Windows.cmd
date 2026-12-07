@echo off
reg add "HKCU\Control Panel\Desktop" /v SCRNSAVE.EXE /t REG_SZ /d "%~dp0JohnnyCastaway.scr" /f >nul
if errorlevel 1 goto erro
reg add "HKCU\Control Panel\Desktop" /v ScreenSaveActive /t REG_SZ /d 1 /f >nul
if errorlevel 1 goto erro
echo Johnny Castaway selecionado no Windows.
start "" control.exe desk.cpl,,@screensaver
exit /b 0
:erro
echo Nao foi possivel cadastrar o protetor de tela.
pause
exit /b 1
