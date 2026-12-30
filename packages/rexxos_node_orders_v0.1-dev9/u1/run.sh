#!/bin/sh
# run.sh NODE -- order U1 for a node without git: can it run µMIs, with KVM, and how fast?  Everything it needs is beside it.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 25 Dec 2026.  Run with sudo.
# It copies the kit to /opt/rexxos-umi-check, starts four µMIs one after the other as a user that ends with the program, with no
# network, 430 MB of memory at most and behind all other work, and removes that folder, its own folder and the archive again.
# The last line is always   U1 RESULT NODE PASS|STOP ...
N=${1:-?}; H=$(cd "$(dirname "$0")" && pwd); PROC=${U1_PROC:-/proc}; K=${U1_OPT:-/opt}/rexxos-umi-check
end() { rm -rf "${K:?}"; [ "$(basename "$H")" = umi-check ] && { rm -f "$H/../umi-check.tar.gz"; rm -rf "${H:?}"; }; echo "U1 RESULT $N $*"; case "$1" in PASS) exit 0 ;; *) exit 1 ;; esac; }
units() { systemctl list-units 'rexxos-*' --state=active --no-legend --no-pager 2>/dev/null | awk '{print $1}' | LC_ALL=C sort | tr '\n' ' '; }
case "$N" in ed209a|ed209b|ed209m) ;; *) end STOP "the node must be named: ed209a, ed209b or ed209m; nothing was changed" ;; esac
[ "$(id -u)" = 0 ] || [ -n "${U1_OPT:-}" ] || end STOP "not root; nothing was changed"
( cd "$H" && sha256sum -c --quiet MANIFEST.sha256 ) || end STOP "the files are not those of the manifest; nothing was started"
FREE=$(awk '/^MemAvailable:/ {print int($2/1024)}' "$PROC/meminfo")
DISK=$(df -Pm "$(dirname "$K")" | awk 'NR==2 {print $4}')
echo "host $(hostname), kernel $(uname -r), $(nproc) processors, load $(cut -d' ' -f1-3 "$PROC/loadavg"), free memory $FREE MB, free disk $DISK MB"
echo "kvm device: $(ls -l /dev/kvm 2>&1 | cut -c1-60)"
[ "${FREE:-0}" -ge 450 ] || end STOP "only ${FREE:-0} MB of memory are free, 450 are needed; nothing was started"
[ "${DISK:-0}" -ge 400 ] || end STOP "only ${DISK:-0} MB of disk are free, 400 are needed; nothing was started"
command -v systemd-run > /dev/null || end STOP "no systemd-run; nothing was started"
BEFORE=$(units); rm -rf "${K:?}"; mkdir -p "$K" && cp -R "$H/kit" "$H/oorexx" "$K/" && chmod -R a+rX,go-w "$K" || end STOP "the kit could not be copied"
G=''; getent group kvm > /dev/null && G='-p SupplementaryGroups=kvm'
echo "start four µMIs, one after the other"
# dev8: no --pipe and no file for the service manager.  SELinux on EL9 does not let process 1 write to a file under /opt, and then the
# unit never starts ("Remote peer disconnected", ed209a and ed209b, 29 Dec 2026; proved by Tom's measurements, REQ-00016903).  The output
# goes to the journal and is read back.
T=$(date +%s); U="rexxos-umi-check-$$"
# shellcheck disable=SC2086
systemd-run --quiet --wait --collect --unit="$U" -p DynamicUser=yes $G -p NoNewPrivileges=yes -p IPAddressDeny=any -p CPUWeight=20 -p IOWeight=20 -p MemoryMax=430M -p OOMScoreAdjust=900 -p RuntimeMaxSec=600 -p Environment=UMI_REXX="$K/oorexx" /bin/sh "$K/kit/bin/umi-starter" check > "$K/run" 2>&1 < /dev/null; RC=$?
journalctl --sync 2>/dev/null; { journalctl -u "$U" --since "@$T" -o cat --no-pager 2>/dev/null; cat "$K/run"; echo "ended with $RC"; } > "$K/out"
cat "$K/out"
[ "$BEFORE" = "$(units)" ] && echo "the same rexxos units are active as before: ${BEFORE:-none}" || echo "ATTENTION: other rexxos units are active than before: before '$BEFORE' now '$(units)'"
R=$(grep -E '^UMI-CHECK ' "$K/out" | tail -1); A=$(sed -n 's/^INFO processors .* accel \([a-z]*\) .*/\1/p' "$K/out")
[ "$R" = "UMI-CHECK PASS" ] || { echo "SELinux $(getenforce 2>/dev/null || echo unknown); denials since the start:"; ausearch -m avc -ts recent 2>/dev/null | grep denied | cut -c1-240 | tail -8; end STOP "${R:-the check gave no result}, accel ${A:-unknown}"; }
[ "$A" = kvm ] || end STOP "the µMIs run, but without KVM (accel ${A:-unknown})"
end PASS "µMIs run with KVM"
