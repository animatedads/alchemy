#!/bin/sh
set -eu
: "${GOPHER:?set GOPHER to LLM Gopher v0.22+}"
T=${TMPDIR:-/tmp}/rx2cpp-sphere.$$
"$GOPHER" --profile rx2cpp context rx2cpp --full > $T.ctx
for id in rx2cpp.start rx2cpp.branch-work rx2cpp.build-and-run rx2cpp.qualification rx2cpp.conditions rx2cpp.tracing rx2cpp.tracebacks rx2cpp.lanes rx2cpp.epoch rx2cpp.environment-symbols rx2cpp.security-managers rx2cpp.performance rx2cpp.test-selection rx2cpp.known-differences rx2cpp.interpreter-bugs rx2cpp.people-and-upstream; do
    grep -q "\"$id\"" $T.ctx || { echo "FAIL context lacks $id"; exit 1; }
done
for term in baseline 'merged commit' 'flat profiles' 'security manager' epoch 'fixed point' trunk pbench2 plan42 \
            CATCH FINALLY THROW 'no-result' r14244 allocator 'test selection' run_group Werror trampoline 'local references' \
            'trace indentation' 'case a fix can break' 'String subclass' 'hot loop' 'pending handler' 'job limit' \
            'restart takes' 'host moves' 'two spellings' 'interpreter mixin' 'inside the turn' 'SIGSEGV' 'NOMETHOD' 'two sizes' r14327 'finds itself' 'sample the running' generator 'callers before code' 'DO WITH' r14383 'names a program can list' 'errors line' 'measure at two sizes' 'the other build' 'names are not identity' 'ask the oracle for every form' 'two duties' 'caller of the other kind' 'look for the refusal' r14482 r14504; do
    "$GOPHER" --profile rx2cpp search "$term" --sphere rx2cpp > $T.s
    grep -q '"class": "FOUND"' $T.s || { echo "FAIL search $term"; exit 1; }
done
rm -f $T.ctx $T.s
echo "PASS RX2CPP SPHERE v0.28"
