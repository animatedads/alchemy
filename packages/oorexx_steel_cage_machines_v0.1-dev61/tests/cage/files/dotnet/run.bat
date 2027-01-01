@echo off
rem run.bat NAME: start the program twice and say how it ended
echo starting %1 from %~dp0
"%~dp0csharp3.exe" %1 two
if errorlevel 1 (echo it ended with %ERRORLEVEL%) else (echo it ended well)
"%~dp0csharp3.exe" crash 2>nul
echo the second ended with %ERRORLEVEL%
if not exist "%~dp0log" mkdir "%~dp0log"
echo %1 was run> "%~dp0log\last.txt"
exit /b 3
