#!/usr/bin/env bash
# Load the class packages exactly as Deployment does: directory of each file
# on REXX_PATH, package root absent, and an unrelated current directory.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
rexx="${REXX_BIN:-rexx}"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
cd "$scratch"
api_src="${STORAGE_API_CLIENT_SRC:-$root/../oorexx_api_client_v0.4.1/src}"
export REXX_PATH="$root/src:$api_src"
# Exercise all affected classes independently, not just after another class
# has been loaded from a package-relative path in the same interpreter.
for cls in StorageStreaming StorageBinding StorageFuse StorageFuseRpc StorageGoogleDrive StorageRelation StorageApiClientBridge; do
  printf "say 'PASS isolated namespace %s'\n::requires '%s.cls'\n" "$cls" "$cls" > "$scratch/probe.rex"
  "$rexx" "$scratch/probe.rex"
done
# Windows, checkpoints, large offsets and end-to-end verified transfer.
for test in test_large_file_precision test_streaming_checkpoint test_streaming_transfer; do
  "$rexx" "$root/tests/$test.rex"
done
echo 'PASS STORAGE FABRIC isolated deployment namespace'
