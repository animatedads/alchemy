#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
S="$ROOT/src/WebDavStreaming.cls"
H="$ROOT/src/WebDavHttpsAdapter.cls"
ST="$ROOT/src/WebDavState.cls"
C="$ROOT/src/WebDavCore.cls"
fail(){ echo "FAIL $*" >&2; exit 1; }
pass(){ echo "PASS $*"; }

grep -q '^::class WebDavHttpsStreamingAdapter public' "$S" || fail 'HTTPS streaming adapter missing'
grep -q "server~requestBodyStream(self,'beginRequestBody')" "$S" || fail 'HTTPS body stream registration missing'
grep -q '^::class WebDavHttpsUploadConsumer public' "$S" || fail 'upload consumer missing'
grep -q 'return session~nextMaximum' "$S" || fail 'dynamic request backpressure missing'
grep -q 'return session~acceptChunk(dataArg)' "$S" || fail 'bounded upload chunk handoff missing'
grep -q 'outcome=session~commit' "$S" || fail 'upload commit missing'
grep -q 'return session~abort' "$S" || fail 'disconnect abort cleanup missing'
grep -q 'HttpResponse~stream(source,total,200,contentType,65536)' "$H" || fail 'full GET does not use HTTPS response streaming'
grep -q '^::class WebDavLocalFileByteSourceFactory public' "$ST" || fail 'fresh byte source factory missing'
grep -q 'registerLocalFile(ref,stagePath)' "$C" || fail 'staged commit does not register source factory'
grep -q 'registerLocalFile(ref,sinkArg~verificationPath)' "$C" || fail 'bounded source PUT does not register source factory'

for media in card-deck paper-listing awstape; do
  grep -q "$media" "$S" || fail "missing sequential-media stream exclusion $media"
done
if grep -q 'full streaming GET requires HTTPS streaming response support' "$H"; then
  fail 'obsolete 501 full-GET host gap remains'
fi
pass 'WebDAV streaming integration source invariants'
pass 'WebDAV dev6 HTTPS streaming static contract'
