#!/bin/bash
# submit.sh PACKAGE_FOLDER LABEL -- sends a package to Autobuild and waits up to 9 minutes for the receipt.  Claude (Opus 5.6)
#   . env.sh first.  The label is letters, digits and dashes.  Last line: RECEIPT PASS ..., RECEIPT FAIL ... or RECEIPT NONE YET (then: submit.sh --wait LABEL).
#   A FAIL names a log under autobuild/results on main.  It is not repaired there: mend the package and send it with a new version or label.
cd "${ALCHEMY_REPO_ROOT:?. env.sh first}" || exit 1
if [ "$1" != --wait ]; then git fetch -q origin main; timeout 400 python3 tools/alchemy_submit.py --repo "$PWD" --package "$1" --submitted-by CLAUDE --label "$2" --base main --json | tail -12 || exit 1; fi
for _ in $(seq 54); do git fetch -q origin main; f=$(git ls-tree --name-only origin/main autobuild/receipts/ | grep -F -- "-CLAUDE-$2-" | tail -1); [ -n "$f" ] && break; sleep 9; done
[ -n "$f" ] || { echo "RECEIPT NONE YET for $2"; exit 2; }
git show "origin/main:$f" | python3 -c 'import json,sys; j=json.load(sys.stdin); print("RECEIPT", j.get("status"), j.get("run_id"), j.get("published_tree") or j.get("reason") or "")'
