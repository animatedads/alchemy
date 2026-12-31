#!/bin/sh
# run_tests.sh -- checks this package itself; no QEMU, no root, nothing installed.  Claude (Opus 5.6)
#   REPO_ROOT or ALCHEMY_REPO_ROOT, and rexx on the PATH.
set -u; cd "$(dirname "$0")" || exit 1; H=$PWD; R=${ALCHEMY_REPO_ROOT:-${REPO_ROOT:?}}; bad=0; W=$(mktemp -d); trap 'rm -rf "${W:?}"' EXIT
ok() { if [ "$2" = 0 ]; then echo "PASS $1"; else echo "FAIL $1"; bad=1; fi; }
for f in *.sh tools/*.sh; do bash -n "$f"; ok "$f parses" $?; done
(cd prebuilt && sha256sum -c --quiet SHA256SUMS); ok "the prebuilt parts are whole" $?
mkdir -p "$W/repo/packages"; ln -s "$R/spheres" "$W/repo/spheres"; ln -s "$H" "$W/repo/packages/rexxos_grid_workbench_v0.1-dev1"
ALCHEMY_REPO_ROOT=$W/repo rexx tools/sphere.rex examples/handover.sphere "$W/out" > "$W/o" 2>&1; c=$?; grep -q '^PASS grid-handover sphere: 4 articles' "$W/o" && [ $c = 0 ]; ok "sphere.rex makes the handover sphere, and it passes its own test" $? ; [ $bad = 0 ] || cat "$W/o"
sed 's/^V: handover section 3$/V: nothing section 3/' examples/handover.sphere > "$W/bad.sphere"; ALCHEMY_REPO_ROOT=$W/repo rexx tools/sphere.rex "$W/bad.sphere" "$W/out2" > "$W/o" 2>&1; [ $? = 1 ] && grep -q '^STOP gh.stop: V: names no SOURCE' "$W/o"; ok "a spec that names no source is refused" $?
sed -n '/^RUN THESE FOUR/,/^REPLY/p' orders/G13_A.txt | grep -E '^(git|tar|sh|curl) ' > "$W/cmds"; [ "$(wc -l < "$W/cmds")" = 5 ] && ! grep -q "[\"'|<>\`;&]" "$W/cmds"; ok "the order's five commands have no quotes, pipes or redirections" $?
for w in 'AUTHORITY' 'NEVER' 'This order ends at your reply' 'RUN RESULT G13_A'; do grep -q "$w" orders/G13_A.txt; ok "the order has: $w" $?; done
for f in $(grep -oE '`(tools|orders|examples)/[a-zA-Z0-9_.]+`' README.md HANDOVER.md | cut -d'`' -f2 | sort -u); do case "$f" in orders/P12_A.order) continue;; esac; [ -e "$f" ]; ok "named in the texts, and here: $f" $?; done
! grep -rlE 'BEGIN [A-Z ]*PRIVATE KEY' . ; ok "no private key in the package" $?
[ $bad = 0 ] && echo "RESULT PASS" || { echo "RESULT FAIL"; exit 1; }
