#!/usr/bin/env bash
# Fake curl for test_fc_rosetta.rex: plays Anthropic /v1/messages (config on stdin, the
# estate Anthropic client's contract) and the local OpenAI-compatible bridge (the estate
# openai_compat client's contract).  Every call is logged to $FC_FAKE_DIR/calls.log.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.5), free-coder chat, 18 Dec 2026.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
R="$HERE/replies"
KEY='FAKE-ANT-KEY-5150'
for a in "$@"; do
  case "$a" in *"$KEY"*) echo 'key leaked onto argv' >&2; exit 91 ;; esac
done
log="$FC_FAKE_DIR/calls.log"

cfg=''; header=''; output=''; data=''; url=''
args=("$@")
i=0
while (( i < ${#args[@]} )); do
  a="${args[$i]}"
  case "$a" in
    --config) cfg="${args[$((i+1))]}"; i=$((i+2)) ;;
    --dump-header) header="${args[$((i+1))]}"; i=$((i+2)) ;;
    --output) output="${args[$((i+1))]}"; i=$((i+2)) ;;
    --data-binary) data="${args[$((i+1))]#@}"; i=$((i+2)) ;;
    --proto|--max-time|--request|--header|--max-redirs) i=$((i+2)) ;;
    --*) i=$((i+1)) ;;
    *) url="$a"; i=$((i+1)) ;;
  esac
done

if [[ "$cfg" == "-" ]]; then
  # Anthropic: the whole curl config, key included, arrives on stdin
  conf="$(cat)"
  grep -Fq "x-api-key: $KEY" <<<"$conf" || { echo 'x-api-key missing from stdin config' >&2; exit 94; }
  grep -Fq 'anthropic-version:' <<<"$conf" || { echo 'anthropic-version missing' >&2; exit 95; }
  body="$(printf '%s\n' "$conf" | sed -n 's/^data-binary = @//p')"
  [[ -f "$body" ]] || { echo "request body file missing: $body" >&2; exit 96; }
  if grep -rlqsF "$KEY" /tmp/anthropic_msg_* 2>/dev/null; then echo 'key found in a temp file' >&2; exit 93; fi
  grep -Fq '"cache_control"' "$body" || { echo 'system prompt not cached' >&2; exit 97; }
  grep -Fq 'Plan42 node specification follows' "$body" || { echo 'node specification missing' >&2; exit 98; }
  # Record the model first, then check the thinking setting the real API accepts (24 Dec 2026):
  # Haiku 5.5 {type:disabled}; Sonnet 5.5 and Opus 5.5 refuse disabled and between_tools and take
  # {type:adaptive} with output_config.effort low (dev11, from Tom's live Opus run).
  grep -o '"model":"[^"]*"' "$body" | head -1 >>"$FC_FAKE_DIR/models.log"
  if grep -Fq '"model":"claude-haiku' "$body"; then
    grep -Fq '"thinking":{"type":"disabled"}' "$body" || { echo 'thinking not off (haiku)' >&2; exit 99; }
  else
    grep -Fq '"between_tools"' "$body" && { echo 'thinking between_tools is refused by the API' >&2; exit 99; }
    grep -Fq '"thinking":{"type":"adaptive"}' "$body" || { echo 'thinking not adaptive (sonnet/opus)' >&2; exit 99; }
    grep -Fq '"effort":"low"' "$body" || { echo 'effort not low (sonnet/opus)' >&2; exit 99; }
  fi
  # dev8: the spec label comes from the node specification's Version line
  grep -Fq '{SPEC_LABEL}' "$body" && { echo 'spec label placeholder left in the prompt' >&2; exit 89; }
  grep -Fq '1.9\" (exactly this value' "$body" || { echo 'spec label 1.9 missing from the prompt' >&2; exit 88; }
  # dev7 repair requests: no statement, the broken text and a bracket diagnosis
  if grep -Fq 'specification for task Delta-Task' "$body"; then
    if grep -Fq 'line 47 column 8' "$body"; then echo "anthropic-repair Delta-Task line-47-col-8" >>"$log"; else echo "anthropic-repair Delta-Task no-diagnosis" >>"$log"; fi
    grep -Fq 'DELTA-STATEMENT-MARKER' "$body" && { echo 'statement sent with a repair' >&2; exit 92; }
    cat "$R/anthropic_delta_repaired.json"; exit 0
  fi
  if grep -Fq 'specification for task Beta-Task' "$body"; then echo "anthropic-repair Beta-Task" >>"$log"; cat "$R/anthropic_beta.json"; exit 0; fi
  if grep -Fq 'Task: Delta-Task' "$body"; then echo "anthropic Delta-Task" >>"$log"; cat "$R/anthropic_delta.json"; exit 0; fi
  if grep -Fq 'Task: Alpha-Task' "$body"; then echo "anthropic Alpha-Task" >>"$log"; cat "$R/anthropic_alpha.json"; exit 0; fi
  if grep -Fq 'Task: Beta-Task' "$body"; then echo "anthropic Beta-Task" >>"$log"; cat "$R/anthropic_beta.json"; exit 0; fi
  if grep -Fq 'Task: Gamma-Task' "$body"; then
    echo "anthropic Gamma-Task" >>"$log"
    # first Gamma call: overloaded, so the run must retry
    if [[ ! -f "$FC_FAKE_DIR/gamma_seen" ]]; then touch "$FC_FAKE_DIR/gamma_seen"; cat "$R/anthropic_overloaded.json"; exit 0; fi
    cat "$R/anthropic_gamma.json"; exit 0
  fi
  echo "anthropic UNKNOWN" >>"$log"
  echo '{"type":"error","error":{"type":"invalid_request_error","message":"fixture: unknown task"}}'
  exit 0
fi

# OpenAI-compatible bridge
[[ -n "$header" && -n "$output" && -n "$data" && -n "$url" ]] || { echo 'bridge call missing arguments' >&2; exit 71; }
[[ "$url" == http://127.0.0.1:* ]] || { echo "unexpected bridge url $url" >&2; exit 72; }
grep -Fq '"model":"deepseek-coder-1.3b-openvino"' "$data" || { echo 'bridge model missing' >&2; exit 74; }
grep -Fq 'Plan42 specification:' "$data" || { echo 'plan42 text missing from bridge prompt' >&2; exit 75; }
if grep -qsF "$KEY" "$data" "$cfg"; then echo 'anthropic key sent to bridge' >&2; exit 76; fi
printf 'HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n\r\n' >"$header"
if grep -Fq 'Python module under test (python.py):' "$data"; then
  echo "bridge-unittest" >>"$log"
  cat "$R/bridge_unittest.json" >"$output"
  exit 0
fi
echo "bridge-python" >>"$log"
cat "$R/bridge_python.json" >"$output"
exit 0
