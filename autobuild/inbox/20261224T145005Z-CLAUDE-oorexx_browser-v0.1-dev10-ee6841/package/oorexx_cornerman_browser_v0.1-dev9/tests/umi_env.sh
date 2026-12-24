# ALCHEMY_REPO_ROOT=REPO . umi_env.sh   adds the grid emulator's parent class of a µMI (UmiHost) to the paths; the
# newest version in REPO. No argument: dash gives a sourced file none.
E=$(ls -d "${ALCHEMY_REPO_ROOT:-/nowhere}"/packages/rexxos_grid_emulator_v* 2>/dev/null | sort -V | tail -1)
[ -n "$E" ] || { echo "no rexxos_grid_emulator in ${ALCHEMY_REPO_ROOT:-(ALCHEMY_REPO_ROOT is not set)}"; exit 1; }
export REXX_PATH="$REXX_PATH:$E/src:$E/bin"
export GRID_REXX="$(command -v rexx)"
export UMI_EMULATOR="$E"
