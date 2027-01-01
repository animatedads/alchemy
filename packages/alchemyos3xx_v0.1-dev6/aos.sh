#!/bin/sh
# Sets the paths and runs aos.rex.   ALCHEMY_REPO_ROOT: a clone of animatedads/alchemy (default: the one whose packages/ this folder is in)
AOS_HERE=$PWD; export AOS_HERE; H=$(cd "$(dirname "$0")" && pwd); P=$(cd "${ALCHEMY_REPO_ROOT:-$H/../..}/packages" && pwd) || exit 1; export AOS_EMULATOR="${AOS_EMULATOR:-$P/ibm_4361_oorexx_v0.4-dev24}"
for d in "$AOS_EMULATOR" "$P/oorexx_terminal_machine_v0.22-candidate23" "$P/alchemy_objects_v0.8" "$P/oorexx_crypto_v0.8.3" "$P/msqlshim_v0.21.2" "$P/oorexx_logging_v0.7" "$P/oorexx_logging_stream_target_v0.1"; do [ -d "$d" ] || { echo "missing: $d"; exit 1; }; done
case "$S370_ROOM" in ""|*[!0-9]*) ;; *) [ "$S370_ROOM" -ge 10000000 ] || echo "S370_ROOM=$S370_ROOM is little: under load the emulator grows slower by the minute. Leave it unset, with 6 GB of memory free (README, Room in the heap)";; esac
command -v rexx >/dev/null || { echo "missing: rexx (ooRexx 5.3)"; exit 1; }
export REXX_PATH="$H/src:$AOS_EMULATOR/src:$AOS_EMULATOR/isa:$P/oorexx_terminal_machine_v0.22-candidate23/src:$P/alchemy_objects_v0.8/src:$P/oorexx_crypto_v0.8.3/src:$P/msqlshim_v0.21.2/src:$P/oorexx_logging_v0.7/src:$P/oorexx_logging_stream_target_v0.1/src:$REXX_PATH"
C=$1; V=$2; W=$3; [ -n "$W" ] || exec sed -n '1,16p' "$H/aos.rex"; [ -d "$V" ] || { echo "no such folder: $V"; exit 2; }; mkdir -p "$W" || exit 2; shift 3; V=$(cd "$V" && pwd); W=$(cd "$W" && pwd)
# blocks of instructions in one call, about 13 times faster: built once from the emulator's source, into WORK. Without it everything is stepped in ooRexx, with the same result
[ -f "$W/native/libs370block.so" ] || { command -v g++ >/dev/null && sh "$AOS_EMULATOR/native/build.sh" "$W/native"; } || echo "no block engine (it needs g++ and the headers of ooRexx, OOREXX_HOME): this will take about 13 times longer"
export LD_LIBRARY_PATH="$W/native:$LD_LIBRARY_PATH"
cd "$P/oorexx_logging_stream_target_v0.1/src" && exec rexx "${AOS_PROGRAM:-$H/aos.rex}" "$C" "$V" "$W" "$@"        # that package finds its base from here
