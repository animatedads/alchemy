#!/bin/sh
# install.sh NODE BUNDLE -- order I1: xtpd and the µMI starter on a node that runs µMIs for others.  Run with sudo.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 28 Dec 2026; bundle dev58, 30 Dec 2026.
# It checks everything first and changes nothing when a check fails.  It touches no firewall, no key, no grid part and no MI.  When the
# install fails, the units that it brought are stopped again.  The last line is always   I1 RESULT NODE PASS|STOP ...
N=${1:-?}; B=${2:-?}; R=${I1_ROOT:-}; PROC=${I1_PROC:-/proc}; APPROVED=ed209b
SUM=3b29e4727b24e8f63ceceb4080bd1032eb7de1675d4255d8c138ef0def4b7469
W=''; end() { [ -z "$W" ] || rm -rf -- "${W:?}"; echo "I1 RESULT $N $*"; case "$1" in PASS) exit 0 ;; *) exit 1 ;; esac; }
hide() { sed -E 's/[0-9]{1,3}(\.[0-9]{1,3}){3}/x.x.x.x/g'; }
act() { systemctl is-active "$1.service" 2>/dev/null | head -1; }
[ "$N" = "$APPROVED" ] || end STOP "Tom approved this order for $APPROVED only; nothing was changed"
[ "$(id -u)" = 0 ] || end STOP "not root; nothing was changed"
case "$(hostname)" in "$N"|"$N".*) echo "host $(hostname)" ;; *) echo "ATTENTION this host calls itself $(hostname)" ;; esac
[ "$(sha256sum "$B" 2>/dev/null | cut -c1-64)" = "$SUM" ] || end STOP "$B is not the published bundle; nothing was changed"
[ -c "$R/dev/kvm" ] || end STOP "no /dev/kvm; nothing was changed"
getent group kvm > /dev/null || end STOP "no group kvm; nothing was changed"
[ "$(stat -c '%a %u' "$R/etc/xtpd/service.keys" 2>/dev/null)" = "600 0" ] && grep -q '^umi\.run\.ed209m[[:space:]]' "$R/etc/xtpd/service.keys" || end STOP "the key umi.run.ed209m is not there yet: Tom places it with keys.sh; nothing was changed"
FREE=$(awk '/^MemAvailable:/ {print int($2/1024)}' "$PROC/meminfo"); DISK=$(df -Pm "$R/opt" | awk 'NR==2 {print $4}'); echo "free memory $FREE MB, free disk $DISK MB"
[ "${FREE:-0}" -ge 450 ] || end STOP "only ${FREE:-0} MB of memory are free, 450 are needed; nothing was changed"
[ "${DISK:-0}" -ge 700 ] || end STOP "only ${DISK:-0} MB of disk are free, 700 are needed; nothing was changed"
echo "-- firewall lines for XTP (only read)"
for f in "nft list ruleset" "iptables -S" "firewall-cmd --list-all"; do c=${f%% *}; command -v "$c" > /dev/null 2>&1 && echo "$c: $($f 2>/dev/null | grep -Ei 'protocol 36|protocol xtp|-p 36|-p xtp|value="?(36|xtp)|62801|policy drop|-P INPUT|INPUT.*(reject|drop)' | hide | sed 's/^[[:space:]]*//' | sort -u | head -8 | tr '\n' ';')"; done
W=$(mktemp -d "$R/var/tmp/i1.XXXXXX") || end STOP "no work folder; nothing was changed"
tar -xzf "$B" -C "$W" || end STOP "the bundle does not unpack; nothing was changed"
H=$W/rexxos-node-deploy-0.1-dev58; dep() { s=$1; shift; sh "$H/deploy.sh" "$N" --only=$s --umi-starter "$@" > "$W/out" 2>&1; rc=$?; grep -E 'CHANGE|STOP|WARN|NOTE|FAILED|\[deploy0\]' "$W/out" | hide | cut -c1-260; return $rc; }
X=$(act xtpd); U=$(act rexxos-umi-starter); echo "-- before: xtpd ${X:-none}, starter ${U:-none}"; done="nothing was changed"
undo() { for u in "rexxos-umi-starter $U" "xtpd $X"; do set -- $u; [ "${2:-}" = active ] || systemctl disable --now "$1.service" > /dev/null 2>&1; done; echo "the units that this order started are stopped again"; }
# two steps, each planned when the one before it is in place: the starter's plan looks at the xtpd that is installed
for s in xtpd umi; do
  echo "-- the plan of step $s"; dep $s || end STOP "the plan of step $s ended with an error; $done"
  grep -q 'STOP' "$W/out" && end STOP "the plan of step $s stops; $done"
  grep 'CHANGE' "$W/out" | grep -v 'NO CHANGE' | grep -Eiq 'firewall|nftables|iptables|sshd|rexxos-mu|qemu for|mi image|reboot|setenforce' && end STOP "the plan of step $s holds a change that does not belong here; $done"
  echo "-- apply step $s"; dep $s --apply || { undo; end STOP "step $s ended with an error"; }
  done="xtpd is installed, and its unit is as before"
done
sleep "${I1_WAIT:-15}"
for u in xtpd rexxos-umi-starter; do a=$(act $u); echo "$u: ${a:-none}, started again $(systemctl show -p NRestarts --value $u.service 2>/dev/null) times"; [ "$a" = active ] || { journalctl -u $u.service --no-pager -n 15 2>/dev/null | hide | cut -c1-200; undo; end STOP "$u does not run"; }; done
echo "-- the starter"; tail -n 4 "$R/var/lib/umi-starter/starter.log" 2>/dev/null | hide
grep -q 'ready: .* kvm$' "$R/var/lib/umi-starter/starter.log" 2>/dev/null || { undo; end STOP "the starter is not ready with KVM"; }
echo "-- xtpd"; tail -n 4 "$R/var/log/xtpd.log" 2>/dev/null | hide
dep xtpd,umi; grep 'CHANGE' "$W/out" | grep -qv 'NO CHANGE' && end STOP "it runs, but a second plan still holds changes: see above"
end PASS "xtpd and the starter run, with KVM; nothing has come from ed209m yet"
