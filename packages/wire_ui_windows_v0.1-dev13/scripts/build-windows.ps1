param([Parameter(Mandatory=$true)][string]$OoRexxRoot,[string]$Build="build")
$ErrorActionPreference="Stop"
if (!(Test-Path (Join-Path $OoRexxRoot "include\oorexxapi.h"))) { throw "Missing ooRexx SDK headers" }
if (!(Test-Path (Join-Path $OoRexxRoot "lib\rexx.lib"))) { throw "Missing ooRexx import libraries" }
cmake -S (Join-Path $PSScriptRoot "..") -B $Build -A x64 -DOOREXX_ROOT="$OoRexxRoot"
cmake --build $Build --config Release
