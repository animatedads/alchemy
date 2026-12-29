#!/bin/sh
# The keeper of the cage builder (steel-cage chat) beside a node that was started with CAGEPKG and CAGERUN. It starts each network, sealed.
# sh start_cage.sh CAGE_BUILDER_PACKAGE RUNFOLDER      ALCHEMY_REPO_ROOT names the estate. It ends when RUNFOLDER/keeper.stop is there.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026.
set -eu
CC_HOME="$1"; export CC_HOME; mkdir -p "$2"; unset REXX_PATH; . "$CC_HOME/bin/env.sh"
exec rexx "$CC_HOME/bin/keeper.rex" "$2" 3
