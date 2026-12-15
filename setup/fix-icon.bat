@echo off
rem lime's own icon step fucks up on this machine (it hands ReplaceVistaIcon a relative path
rem and the tool just goes "Failed to open"). so we redo it here with full paths.
rem gets called from Project.xml after every windows build. usage: fix-icon.bat export/release
setlocal

for %%i in ("%~dp0..") do set "ROOT=%%~fi"
set "BUILD=%~1"
if "%BUILD%"=="" set "BUILD=export/release"
set "BUILD=%BUILD:/=\%"

set "BIN=%ROOT%\%BUILD%\windows\bin"
set "EXE=%BIN%\RubyEngine.exe"
set "ICO=%BIN%\icon.ico"
if not exist "%EXE%" goto :eof
if not exist "%ICO%" goto :eof

rem find lime (the local .haxelib one if theres one)
pushd "%ROOT%"
set "LIME="
for /f "usebackq delims=" %%i in (`haxelib libpath lime 2^>nul`) do set "LIME=%%i"
popd
if "%LIME%"=="" goto :eof
set "LIME=%LIME:/=\%"
set "TOOL=%LIME%\templates\bin\ReplaceVistaIcon.exe"
if not exist "%TOOL%" goto :eof

rem the exe can be locked for a sec (antivirus scanning it prob), so try a few times
for /l %%n in (1,1,6) do (
	"%TOOL%" "%EXE%" "%ICO%" 1 >nul 2>&1
	if not errorlevel 1 (
		echo [fix-icon] icon stamped into %EXE%
		exit /b 0
	)
	ping -n 3 127.0.0.1 >nul
)
echo [fix-icon] couldnt stamp the icon, is the game still running?
exit /b 0