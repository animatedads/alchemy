#!/usr/bin/env bash
# Disposable native Database Lab qualification.
# Architecture: Tom Dyer. Code: ChatGPT (GPT-6).
set -euo pipefail
root="$(mktemp -d /tmp/ood-db-native.XXXXXXXX)"
trap 'rm -rf -- "$root"' EXIT
rexx tests/native_graph_smoke.rex "$root"
