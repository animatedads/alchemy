#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$HERE/.." && pwd)
: "${MACROSPACE_ROOT:?Set MACROSPACE_ROOT to oorexx_python_macrospace_poc_v0.31.7-rexxfirst2 root}"

[ -f "$MACROSPACE_ROOT/rexx/animals.cls" ] || { echo "error: Macrospace animals.cls missing" >&2; exit 2; }
[ -e "$MACROSPACE_ROOT/rexx/librexxpython_poc.so" ] || { echo "error: build Macrospace first" >&2; exit 2; }
[ -n "${OOREXX_SPEECH_AZURE_KEY:-${SPEECH_KEY:-}}" ] || { echo "error: Azure Speech key missing" >&2; exit 3; }
if [ -z "${OOREXX_SPEECH_AZURE_REGION:-${SPEECH_REGION:-}}" ] && [ -z "${OOREXX_SPEECH_AZURE_ENDPOINT:-${ENDPOINT:-}}" ]; then
  echo "error: Azure Speech region or endpoint missing" >&2; exit 3
fi

PYTHON=${PYTHON:-python3}
"$PYTHON" -c 'import azure.cognitiveservices.speech' >/dev/null 2>&1 || { echo "error: Azure Speech SDK not importable by $PYTHON" >&2; exit 4; }

REXX=${REXX:-rexx}
PATHS="$ROOT/src:$MACROSPACE_ROOT/rexx"
[ -z "${ALCHEMY_OBJECTS_ROOT:-}" ] || PATHS="$PATHS:$ALCHEMY_OBJECTS_ROOT/src"
[ -z "${FOREIGN_RUNTIME_ROOT:-}" ] || PATHS="$PATHS:$FOREIGN_RUNTIME_ROOT/rexx"
[ -z "${CRYPTO_ROOT:-}" ] || PATHS="$PATHS:$CRYPTO_ROOT/src"
export REXX_PATH="$PATHS${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$MACROSPACE_ROOT/rexx${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

RAW=${OOREXX_SPEECH_STREAM_PCM:-/tmp/oorexx-azure-tts-stream.pcm}
WAV=${OOREXX_SPEECH_STREAM_WAV:-/tmp/oorexx-azure-tts-stream.wav}
rm -f -- "$RAW" "$WAV"
"$REXX" "$ROOT/tests/live_azure_tts_stream.rex" "$ROOT/python" "$RAW"

if command -v ffmpeg >/dev/null 2>&1; then
  RATE=24000
  case "${OOREXX_SPEECH_AUDIO_PROFILE:-}" in
    telephony-8k|TELEPHONY-8K) RATE=8000 ;;
    speech-16k|SPEECH-16K) RATE=16000 ;;
  esac
  ffmpeg -v error -y -f s16le -ar "$RATE" -ac 1 -i "$RAW" "$WAV"
  echo "WAV $WAV"
  if [ "${OOREXX_SPEECH_PLAY:-0}" = 1 ]; then
    if command -v aplay >/dev/null 2>&1; then aplay "$WAV"
    elif command -v paplay >/dev/null 2>&1; then paplay "$WAV"
    elif command -v ffplay >/dev/null 2>&1; then ffplay -nodisp -autoexit "$WAV"
    fi
  fi
else
  echo "RAW PCM retained at $RAW (16-bit mono; rate follows OOREXX_SPEECH_AUDIO_PROFILE); ffmpeg not found, WAV not created" >&2
fi
