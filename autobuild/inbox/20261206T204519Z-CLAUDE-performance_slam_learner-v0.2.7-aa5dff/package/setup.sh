#!/bin/sh
# setup.sh - install what the performance_slam Learner needs, then check it.
#
# Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
#
# Shell, not ooRexx, because it runs before the ooRexx/Python environment
# it creates exists.  Everything after this is ooRexx (bin/learn.rex).
#
#   1. ooRexx with Josep Maria Blasco's python.cls: sources
#      ~/alchemy-autobuild/rexxenv.sh when present (the r13762 beta the
#      bridge is installed into), and checks rexx and python.cls are found
#   2. a Python venv at ~/.venvs/slam_learner with mediapipe, opencv,
#      numpy, pocketsphinx and yt-dlp (the bridge uses this venv through
#      ORX_PYTHON; nothing is installed into the system Python)
#   3. the three MediaPipe Tasks models into models/, with their SHA-256
#      recorded on first download in models/MODELS.sha256 and verified on
#      every later run (trust on first use: Google publishes no digests)
#   4. env.sh: source it before running bin/learn.rex
#   5. rexx bin/learn.rex check, then rexx bin/learn.rex selftest
#
# Re-running is safe: present things are checked, not re-fetched.
set -eu
cd "$(dirname "$0")"
ROOT=$(pwd)
VENV=${SLAM_LEARNER_VENV:-$HOME/.venvs/slam_learner}
say() { printf '%s [setup] %s\n' "$(date '+%Y%m%d %H:%M:%S')" "$*"; }
fail() { say "FAIL $*"; exit 1; }

# 1. ooRexx and the bridge
if [ -f "$HOME/alchemy-autobuild/rexxenv.sh" ]; then
  # shellcheck disable=SC1091
  . "$HOME/alchemy-autobuild/rexxenv.sh"
  say "sourced ~/alchemy-autobuild/rexxenv.sh"
fi
command -v rexx >/dev/null || fail "no rexx on the PATH"
say "rexx: $(command -v rexx) - $(rexx -v 2>&1 | head -1)"
PYCLS=""
for d in $(printf '%s' "${REXX_PATH:-}" | tr ':' ' ') $(dirname "$(command -v rexx)") "$(dirname "$(command -v rexx)")/../lib/oorexxpython"; do
  if [ -f "$d/python.cls" ]; then PYCLS="$d/python.cls"; break; fi
done
[ -n "$PYCLS" ] || say "WARN python.cls not found on REXX_PATH or beside rexx; the bridge's install.rex should have put it in ooRexx - check before running"
[ -n "$PYCLS" ] && say "python.cls: $PYCLS"
command -v ffmpeg >/dev/null || fail "no ffmpeg (openSUSE: zypper install ffmpeg-6 from Packman, or ffmpeg-7)"
command -v ffprobe >/dev/null || fail "no ffprobe"
say "ffmpeg: $(ffmpeg -version | head -1)"

# 2. Python venv
PY=${SLAM_LEARNER_PYTHON:-python3}
command -v "$PY" >/dev/null || fail "no $PY"
if [ ! -x "$VENV/bin/python" ]; then
  say "creating venv $VENV"
  "$PY" -m venv "$VENV"
fi
say "installing/updating Python packages in $VENV"
"$VENV/bin/python" -m pip install --quiet --upgrade pip
"$VENV/bin/python" -m pip install --quiet --upgrade mediapipe numpy pocketsphinx yt-dlp
"$VENV/bin/python" -c "import mediapipe, cv2, numpy, pocketsphinx; print('mediapipe', mediapipe.__version__, 'opencv', cv2.__version__, 'numpy', numpy.__version__)"

# 3. models
mkdir -p models
BASE=https://storage.googleapis.com/mediapipe-models
fetch() {
  name=$1 url=$2
  if [ ! -s "models/$name" ]; then
    say "downloading $name"
    curl -fsSL -o "models/$name.part" "$url" || fail "download failed: $url"
    mv "models/$name.part" "models/$name"
  fi
  sum=$(sha256sum "models/$name" | cut -d' ' -f1)
  if grep -q " $name\$" models/MODELS.sha256 2>/dev/null; then
    want=$(grep " $name\$" models/MODELS.sha256 | cut -d' ' -f1)
    [ "$sum" = "$want" ] || fail "models/$name SHA-256 $sum differs from the recorded $want"
    say "ok $name $sum"
  else
    echo "$sum $name" >> models/MODELS.sha256
    say "recorded $name $sum (first download)"
  fi
}
fetch face_landmarker.task "$BASE/face_landmarker/face_landmarker/float16/1/face_landmarker.task"
fetch pose_landmarker_full.task "$BASE/pose_landmarker/pose_landmarker_full/float16/1/pose_landmarker_full.task"
fetch hand_landmarker.task "$BASE/hand_landmarker/hand_landmarker/float16/1/hand_landmarker.task"

# 4. env.sh
cat > env.sh <<EOF
# source this before running bin/learn.rex (written by setup.sh)
[ -f "\$HOME/alchemy-autobuild/rexxenv.sh" ] && . "\$HOME/alchemy-autobuild/rexxenv.sh"
export ORX_PYTHON="$VENV/bin/python"
# MediaPipe/LiteRT native logging: errors only (it floods the terminal)
export GLOG_minloglevel=2 TF_CPP_MIN_LOG_LEVEL=3
export REXX_PATH="$ROOT/src:$ROOT/vendor\${REXX_PATH:+:\$REXX_PATH}"
EOF
say "wrote env.sh"

# 5. check and self-test
# shellcheck disable=SC1091
. ./env.sh
rexx bin/learn.rex check || say "WARN check reported problems (see above)"
rexx bin/learn.rex selftest || fail "selftest failed - see work/learner.log"
say "done. Next: edit config/channels.json (url, enabled), then:"
echo
echo "  . ./env.sh"
echo "  rexx bin/learn.rex all"
echo
