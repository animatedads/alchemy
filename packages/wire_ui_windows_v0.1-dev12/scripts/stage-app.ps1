param(
  [Parameter(Mandatory=$true)][string]$OoRexxRoot,
  [string]$Build="build",
  [string]$Stage="stage",
  [string]$EstateRepoRoot=""
)
$ErrorActionPreference="Stop"
& "$PSScriptRoot\stage-windows-runtime.ps1" -OoRexxRoot $OoRexxRoot -Stage $Stage
$bin=Join-Path $Stage "bin"; New-Item -ItemType Directory -Force $bin | Out-Null
Copy-Item -Force (Join-Path $Build "Release\wire_ui_windows.exe") (Join-Path $bin "wire-ui.exe")
foreach($dir in @("rexx","definitions","contracts","assets")){Copy-Item -Recurse -Force (Join-Path $PSScriptRoot "..\$dir") $Stage}
Write-Host "Staged runnable Wire UI Windows application at $Stage"

# Windows resolves link-time imports before wWinMain; keep private DLLs beside EXE.
$runtimeBin=Join-Path $Stage "runtime\oorexx\bin"
foreach($dll in @("rexx.dll","rexxapi.dll")){
  if(!(Test-Path (Join-Path $runtimeBin $dll))){throw "Missing private runtime DLL: $dll"}
}
Copy-Item -Force (Join-Path $runtimeBin "*.dll") $bin

# Qualification only: stage the pinned estate source packages, never a guessed version.
if($EstateRepoRoot -ne ""){
  foreach($dep in @("wire_ui_server_v0.17","alchemy_objects_v0.8","oorexx_crypto_v0.8.5")){
    $source=Join-Path $EstateRepoRoot "packages\$dep\src"
    if(!(Test-Path $source -PathType Container)){throw "Missing pinned dependency: $source"}
    $target=Join-Path $Stage "dependencies\$dep"
    New-Item -ItemType Directory -Force $target | Out-Null
    if(Test-Path (Join-Path $target "src")){Remove-Item -Recurse -Force (Join-Path $target "src")}
    Copy-Item -Recurse -Force $source $target
  }
}
