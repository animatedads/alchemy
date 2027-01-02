@echo off
rem os4env.cmd - sets what the platform needs, for a first try on Windows.  Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6).
rem NOT TRIED ON WINDOWS. Run it from the folder of the package (the one with as400.rex):  os4env.cmd
if not exist tools\paths.rex (echo os4env.cmd: go into the folder of the package first & exit /b 1)
for /f "delims=" %%L in ('rexx tools\paths.rex cmd') do call %%L
rexx tools\paths.rex check | findstr /v /b "ok"
