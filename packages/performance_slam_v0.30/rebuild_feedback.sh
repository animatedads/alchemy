#!/bin/sh
# Deterministic, local-only timing training. Existing v0.28 capture trial
# must already have been reconstructed from the authorised private cohort.
set -eu
cd "$(dirname "$0")"
[ ! -e work ] || { echo 'Work already exists; use a fresh local copy to reproduce'; exit 2; }
base=../performance_slam_v0.28
cal=../performance_slam_v0.23/performance_slam_v0.14_upper_body/data/body_calibration.json
[ -s "$base/tracks/ph.json" ] && [ -s "$base/report/ph_plan.json" ] && [ -s "$base/work/trial_compose.json" ] || { echo 'Rebuild v0.28 cohort trial first'; exit 2; }
mkdir -p work/base
rexx code/measure_guarded.rex "$base/tracks/ph.json" "$cal" work/base/measure.json
rexx code/retime_plan.rex "$base/report/ph_plan.json" "$base/report/ph_plan.json" work/base/measure.json warp 0 work/base/schedule.json
for pair in w065:warp:0.65 w100:warp:1 s100:shift:1 t100:transition:1; do
 label=${pair%%:*};strategy=${pair#*:}
 sh run_variant.sh "$label" "$base/report/ph_plan.json" work/base/measure.json "$strategy"
done
rexx code/select_candidate.rex work/base/measure.json work/selection_initial.json work/w065 work/w100 work/s100 work/t100
rexx code/combine_schedules.rex work/base/schedule.json work/base/measure.json work/hybrid_schedule.json work/w065 work/w100 work/s100 work/t100
sh run_schedule.sh hybrid work/hybrid_schedule.json
winner=$(node -p "require('./work/selection_initial.json').winner")
case "$winner" in
 baseline) sh run_variant.sh refine "$base/report/ph_plan.json" work/base/measure.json transition:0.7 ;;
 work/w065|work/w100|work/s100|work/t100) sh run_variant.sh refine "$winner/plan.json" "$winner/measure.json" transition:0.7 ;;
 *) echo 'Invalid winner';exit 2;;
esac
rexx code/select_candidate.rex work/base/measure.json work/selection.json work/w065 work/w100 work/s100 work/t100 work/hybrid work/refine
winner=$(node -p "require('./work/selection.json').winner")
case "$winner" in
 baseline) echo 'No qualifying improvement; retain v0.28';exit 0 ;;
 work/w065|work/w100|work/s100|work/t100|work/hybrid|work/refine)
 mkdir -p tracks;cp "$winner/track.json" tracks/ph.json
 echo "Candidate saved locally; actual browser qualification still required: $winner";;
 *) echo 'Invalid winner';exit 2;;
esac
