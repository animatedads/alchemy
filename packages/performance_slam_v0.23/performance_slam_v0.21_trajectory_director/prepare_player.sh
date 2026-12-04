#!/bin/sh
set -eu
cd "$(dirname "$0")"
[ "$#" -ge 1 ] || { echo "Usage: sh prepare_player.sh xbot OR sh prepare_player.sh ybot '/path/to/Y Bot.fbx'"; exit 2; }
tag=$1
base=$(realpath ../performance_slam_v0.14_upper_body)/player
guard=$(realpath ../performance_slam_v0.18_character_collision)
trial=$(realpath ../performance_slam_v0.19_reverse_trial)
case "$tag" in
 xbot)
  rig="$guard/config/collision_rig.json"; fbx="$base/xbot.fbx"
  ;;
 ybot)
  [ "$#" -eq 2 ] || { echo 'Supply calibrated Y Bot FBX path'; exit 2; }
  rig="$(realpath ../performance_slam_v0.20_ybot_trial)/config/collision_rig.json"; fbx=$(realpath "$2")
  expected=49b7a734bbdf4a6074f23f36b199748b92a59e1d463f7148480189b80b7d19eb
  actual=$(sha256sum "$fbx" | cut -d ' ' -f 1)
  [ "$actual" = "$expected" ] || { echo 'Y Bot asset differs from calibration'; exit 2; }
  ;;
 *) echo 'Unknown body'; exit 2;;
esac
dest="player-$tag"
[ ! -e "$dest" ] || { echo 'Prepared player already exists; refusing overwrite'; exit 2; }
mkdir "$dest"
for f in audio_clock.js skin_materials.js facecap.glb index.html reference_calibration.json package.json package-lock.json serve.rex skin; do cp -r "$base/$f" "$dest/"; done
cp "$fbx" "$dest/$tag.fbx"
cp "code/${tag}_player.js" "$dest/body_player.js"
cp code/trajectory_guard.js code/director_camera.js "$guard/code/collision_guard.js" "$guard/code/framing.json" config/trajectory_policy.json "$dest/"
cp "$rig" "$dest/collision_rig.json"
cp "$trial/audio/phoebe.wav" "$dest/audio.wav"
cp "$trial/audio/audio_performance.json" "$dest/"
cp "tracks/$tag.json" "$dest/ollie.json"
cp tracks/director_plan.json "$dest/"
cd "$dest"
npm ci
echo "From $dest run rexx serve.rex; fixed shot: http://127.0.0.1:8765/?profile=ollie"
echo "Director plan: http://127.0.0.1:8765/?profile=ollie&director=1"
