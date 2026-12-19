#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
repo="$(printenv ALCHEMY_REPO_ROOT || true)"
if [ -z "$repo" ]; then repo="$(git -C "$root" rev-parse --show-toplevel)"; fi
source="$repo/packages/camera_behaviour_oorexx_v0.56/CameraFFmpegMediaSource.cls"
printf '%s  %s\n' 063ff264bfd08d1a2ffb7b3808959c3dd4d6935df0897dbb91c212c43bc24746 "$source" | sha256sum -c --status
printf "Camera v0.56 source checksum: OK\n"
temporary="$(mktemp -d)"
trap 'rm -rf "$temporary"' EXIT
# Load the unchanged Camera luma classes from the pinned source without FFmpeg.
awk '/^::class CameraLumaActivityCell public/{copy=1} /^::class CameraSourceSegment public/{copy=0} copy{print}' "$source" > "$temporary/CameraLumaQualification.cls"
test -s "$temporary/CameraLumaQualification.cls"
export REXX_PATH="$root/src:$temporary"
rexx_command="$(printenv REXX_COMMAND || true)"
if [ -z "$rexx_command" ]; then rexx_command=rexx; fi
"$rexx_command" "$root/integration-tests/camera_luma.rex"
