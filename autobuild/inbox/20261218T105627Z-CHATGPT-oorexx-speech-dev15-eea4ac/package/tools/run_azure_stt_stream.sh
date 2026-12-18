#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$HERE/.." && pwd)
: "${MACROSPACE_ROOT:?Set MACROSPACE_ROOT to oorexx_python_macrospace_poc_v0.31.7-rexxfirst2 root}"
: "${OOREXX_SPEECH_STT_INPUT:?Set OOREXX_SPEECH_STT_INPUT to a WAV/audio file for transcription}"

[ -f "$MACROSPACE_ROOT/rexx/animals.cls" ] || { echo "error: Macrospace animals.cls missing" >&2; exit 2; }
[ -e "$MACROSPACE_ROOT/rexx/librexxpython_poc.so" ] || { echo "error: build Macrospace first" >&2; exit 2; }
[ -n "${OOREXX_SPEECH_AZURE_KEY:-${SPEECH_KEY:-}}" ] || { echo "error: Azure Speech key missing" >&2; exit 3; }
if [ -z "${OOREXX_SPEECH_AZURE_REGION:-${SPEECH_REGION:-}}" ] && [ -z "${OOREXX_SPEECH_AZURE_ENDPOINT:-${ENDPOINT:-}}" ]; then
  echo "error: Azure Speech region or endpoint missing" >&2; exit 3
fi
command -v ffmpeg >/dev/null 2>&1 || { echo "error: ffmpeg required to prepare 8kHz mono PCM" >&2; exit 4; }

PYTHON=${PYTHON:-python3}
"$PYTHON" -c 'import azure.cognitiveservices.speech' >/dev/null 2>&1 || { echo "error: Azure Speech SDK not importable by $PYTHON" >&2; exit 4; }

REXX=${REXX:-rexx}
PATHS="$ROOT/src:$MACROSPACE_ROOT/rexx"
[ -z "${ALCHEMY_OBJECTS_ROOT:-}" ] || PATHS="$PATHS:$ALCHEMY_OBJECTS_ROOT/src"
[ -z "${FOREIGN_RUNTIME_ROOT:-}" ] || PATHS="$PATHS:$FOREIGN_RUNTIME_ROOT/rexx"
[ -z "${CRYPTO_ROOT:-}" ] || PATHS="$PATHS:$CRYPTO_ROOT/src"
export REXX_PATH="$PATHS${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$MACROSPACE_ROOT/rexx${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

RAW=${OOREXX_SPEECH_STT_RAW:-/tmp/oorexx-azure-stt-input-8k.pcm}
rm -f -- "$RAW"
ffmpeg -v error -y -i "$OOREXX_SPEECH_STT_INPUT" -f s16le -ar 8000 -ac 1 "$RAW"
"$REXX" "$ROOT/tests/live_azure_stt_stream.rex" "$ROOT/python" "$RAW"
rm -f -- /tmp/oorexx-azure-stt-push.pcm
