@echo off
rem ooRexx/WASM rexxc (Node, host file system), for Windows
setlocal
set "REXX_PATH=%~dp0;%REXX_PATH%"
node "%~dp0rexx.js" --orx-wasm-rexxc %*
