#!/usr/bin/env bash
# Usage: source activate.sh /absolute/path/to/private/runtime
if [ "$#" -ne 1 ] || [ ! -x "$1/ooRexx/bin/rexx" ] || [ ! -x "$1/capture-native-env/bin/python" ] || [ ! -f "$1/bridge/python.cls" ]; then
  echo 'Usage: source activate.sh PRIVATE_RUNTIME_ROOT (built ooRexx, bridge and capture-native-env)' >&2
  return 2
fi
SLAM_RUNTIME=$(cd "$1" && pwd)
export OOREXX_HOME="$SLAM_RUNTIME/ooRexx"
export PATH="$OOREXX_HOME/bin:$PATH"
export REXX_PATH="$SLAM_RUNTIME/bridge${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$SLAM_RUNTIME/bridge:$OOREXX_HOME/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export ORX_PYTHON="$SLAM_RUNTIME/capture-native-env/bin/python"
export PYTHONPATH="$SLAM_RUNTIME/bridge${PYTHONPATH:+:$PYTHONPATH}"
