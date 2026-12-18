#!/bin/sh
set -eu
[ "$#" -eq 8 ] || { echo 'Usage: compose_and_qualify.sh v031-track turns expression-library opaque-profile rest-frame calibration rig trajectory-kernel';exit 2; }
root=$(CDPATH='' cd -- "$(dirname "$0")" && pwd)
before=$(realpath "$1");turns=$(realpath "$2");expr=$(realpath "$3");profile=$4;rest=$5;cal=$(realpath "$6");rig=$(realpath "$7");kernel=$(realpath "$8")
cd "$root"
# Never overwrite a working run or a previously qualified track.
[ ! -e work/run ] || { echo 'Refusing to overwrite work/run';exit 2; }
mkdir -p work/run
export REXX_PATH="$root/code:${REXX_PATH:-}"
rexx code/compose_turns.rex "$before" "$turns" "$expr" "$profile" "$rest" "$cal" work/run/unqualified.json work/run/turn_report.json
node - "$cal" "$rig" "$kernel" <<'NODE'
const fs=require('node:fs');const [calibration,rig,kernel]=process.argv.slice(2);
const base='work/run/';
const config={calibration,rig,kernel,kernelInput:base+'trajectory.in',kernelOutput:base+'trajectory.out',input:base+'unqualified.json',output:base+'qualified.json',report:base+'trajectory_report.json',lookAheadFrames:12,rateCapsDegSec:[180,300,400,540]};
fs.writeFileSync(base+'trajectory_config.json',JSON.stringify(config));
NODE
rexx ../performance_slam_v0.23/performance_slam_v0.21_trajectory_director/code/trajectory_filter.rex work/run/trajectory_config.json
rexx code/apply_rest_blinks.rex work/run/qualified.json "$expr" "$profile" work/run/final.json work/run/blink_report.json
echo 'Next: prepare the local v0.31 A/B player with final.json; require actual browser qualification before release.'
