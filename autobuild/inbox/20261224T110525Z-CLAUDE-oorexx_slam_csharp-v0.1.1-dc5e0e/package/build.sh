#!/bin/bash
# build.sh -- builds the loader, the estate's bridge and the judge into build/.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24.
# Needs: g++, a .NET 10 (or later) SDK, ooRexx 5 with its headers, and
# oorexx_dotnet_alchemy v0.2.15 (from ALCHEMY_REPO_ROOT, or set ALCHEMY_DOTNET).
# Set OOREXX_INCLUDE and OOREXX_LIB if they are not found beside rexx.
set -eu
cd "$(dirname "$0")"
die(){ echo "ERROR: $*" >&2; exit 1; }
net=${DOTNET_ROOT:-}
if [ -z "$net" ]; then d=$(command -v dotnet || true); [ -n "$d" ] && net=$(dirname "$(readlink -f "$d")"); fi
for d in /usr/share/dotnet /usr/lib/dotnet /usr/lib64/dotnet /usr/local/share/dotnet /opt/dotnet "${HOME:-/nonexistent}/.dotnet"; do
  [ -d "$net/sdk" ] && break
  net=$d
done
[ -x "$net/dotnet" ] && [ -d "$net/sdk" ] || die "no .NET SDK (looked on PATH, in the usual folders and in ~/.dotnet): set DOTNET_ROOT"
export DOTNET_ROOT=$net DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
bridge=${ALCHEMY_DOTNET:-${ALCHEMY_REPO_ROOT:-}/packages/oorexx_dotnet_alchemy_v0.2.15}
[ -f "$bridge/native/alchemy_clr_package.cpp" ] || die "oorexx_dotnet_alchemy not found: set ALCHEMY_REPO_ROOT or ALCHEMY_DOTNET"
root=$(dirname "$(dirname "$(readlink -f "$(command -v rexx)")")")
inc=${OOREXX_INCLUDE:-$root/include}; lib=${OOREXX_LIB:-$root/lib}
[ -f "$inc/oorexxapi.h" ] || die "oorexxapi.h not found: set OOREXX_INCLUDE"
unix=; [ -d "$inc/platform/unix" ] && unix=-I$inc/platform/unix
roslyn=$(ls -d "$net"/sdk/*/Roslyn/bincore | sort -V | tail -1)
mkdir -p build work
cp -r "$bridge/dotnet" work/ && chmod -R u+w work
for s in "$bridge/native/alchemy_clr_package.cpp" native/slam_clr_boot.cpp; do
  n=$(basename "$s" .cpp)
  g++ -std=c++17 -O2 -fPIC -shared "$s" -I"$inc" $unix -L"$lib" -Wl,-rpath,"$lib" -lrexx -lrexxapi -ldl -o "build/lib$n.so"
done
"$net/dotnet" build judge/Slam.CSharp.Judge.csproj -c Release -v q -o build -p:RoslynDir="$roslyn" -p:AlchemyDotNet="$PWD/work"
rm -rf judge/bin judge/obj work
[ -f build/Slam.CSharp.Judge.runtimeconfig.json ] || die "the judge did not build"
echo "built with $("$net/dotnet" --version), Roslyn from $roslyn"
