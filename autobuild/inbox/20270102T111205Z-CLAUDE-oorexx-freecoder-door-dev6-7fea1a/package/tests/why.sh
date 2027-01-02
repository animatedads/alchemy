#!/usr/bin/env bash
# why.sh ENGINEFOLDER -- run inside the containment by test_fc_door.rex after a failure: what does
# ooRexx, and then the engine, say here?  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 Jan 2027.
ls -lad /tmp "$TMPDIR"; grep ' /tmp ' /proc/self/mountinfo; df -k . /tmp
rexx -v | head -1
printf 'say "ran"\n::requires "json.cls"\n' > r.rex
rexx r.rex; echo "json.cls rc $?"
rexx "$1/bin/plan42.rex" | tail -5; echo "plan42.rex rc ${PIPESTATUS[0]}"
rexx "$1/bin/starter.rex" | tail -5; echo "starter.rex rc ${PIPESTATUS[0]}"
