#!/bin/sh
# run.sh DECK...  (STATE env overrides start state, default work/aos.state)
cd /home/hatch/workspace/os3xx-overlays || exit 1
H=alchemy/alchemyos3xx; P=alchemy/packages
export PATH="$HOME/workspace/oorexx-local/bin:$PATH"
export REXX_PATH="$PWD/$H/src:$PWD/$P/ibm_4361_oorexx_v0.4-dev17/src:$PWD/$P/ibm_4361_oorexx_v0.4-dev17/isa:$PWD/$P/oorexx_terminal_machine_v0.22-candidate23/src:$PWD/$P/alchemy_objects_v0.8/src:$PWD/$P/oorexx_crypto_v0.8.3/src:$PWD/$P/msqlshim_v0.21.2/src:$PWD/$P/oorexx_logging_v0.7/src:$PWD/$P/oorexx_logging_stream_target_v0.1/src"
export LD_LIBRARY_PATH="$PWD/work/native:$LD_LIBRARY_PATH"
exec rexx ~/workspace/flylo-greenscreen-os4/kicks/drive.rex "$PWD/work" "${STATE:-$PWD/work/aos.state}" "$@"
