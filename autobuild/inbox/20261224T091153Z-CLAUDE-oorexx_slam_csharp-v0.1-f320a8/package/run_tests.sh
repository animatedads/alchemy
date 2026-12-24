#!/bin/bash
# Builds what is missing and runs every test.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24.
# DOTNET_ROOT: a .NET 10 SDK. ALCHEMY_REPO_ROOT: the estate's repository.
cd "$(dirname "$0")" || exit 2
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
[ -f build/Slam.CSharp.Judge.dll ] || bash build.sh || exit 2
d=${ALCHEMY_DOTNET:-${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT}/packages/oorexx_dotnet_alchemy_v0.2.15}
e=$d/dependencies
export REXX_PATH="$PWD:$d/rexx:$e/alchemy_foreign_object_v0.2/src:$e/alchemy_objects_v0.8/src:$e/oorexx_logging_v0.7/src:$e/oorexx_runtime_support:$REXX_PATH"
export LD_LIBRARY_PATH="$PWD/build:$LD_LIBRARY_PATH"
bad=0
for t in check_module_version check_pitfalls test_csharp test_runtime; do rexx "tests/$t.rex" || bad=1; done
exit $bad
