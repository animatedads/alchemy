#!/bin/sh
# look.sh NODE -- order X1: what is there of xtpd on this node?  It only reads, and changes nothing.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 27 Dec 2026.  Run with sudo.
# Addresses are printed as x.x.x.x.  The key file is not opened: only whether it is there.
# The last line is always   X1 RESULT NODE JOINED|INSTALLED|ABSENT ...
N=${1:-?}; R=${X1_ROOT:-}; E=$R/etc/xtpd
hide() { sed -E 's/[0-9]{1,3}(\.[0-9]{1,3}){3}/x.x.x.x/g'; }
show() { echo "-- $1"; if [ -f "$R$1" ]; then grep -v '^[[:space:]]*#' "$R$1" | hide | head -40; else echo "(not there)"; fi; }
case "$N" in ed209a|ed209b|ed209f) ;; *) echo "X1 RESULT $N STOP the node must be named: ed209a, ed209b or ed209f"; exit 1 ;; esac
echo "host $(hostname), $(sed -n 's/^PRETTY_NAME=//p' "$R/etc/os-release" 2>/dev/null), kernel $(uname -r), up $(cut -d. -f1 /proc/uptime) s, $(nproc) processors, load $(cut -d' ' -f1-3 /proc/loadavg)"
awk '/^(MemTotal|MemAvailable|SwapFree):/ {printf "%s %d MB  ", $1, $2/1024} END {print ""}' /proc/meminfo
echo "disk free in /opt: $(df -Pm "$R/opt" 2>/dev/null | awk 'NR==2 {print $4}') MB; SELinux: $(getenforce 2>/dev/null || echo none); KVM: $([ -c "$R/dev/kvm" ] && echo there || echo none); git: $(command -v git || echo none)"
echo "-- /opt/rexxos"; ls "$R/opt/rexxos" 2>/dev/null || echo "(not there)"
echo "-- xtpd packages in the kit"; ls "$R/opt/rexxos/xtpd-0.1-dev3/pkg" 2>/dev/null | grep xtpd || echo "(none)"
echo "-- units"; for u in xtpd rexxos-mu rexxos-mu-l2 rexxos-mu-queue rexxos-mu-forwarder rexxos-umi-starter; do echo "$u: $(systemctl is-active $u.service 2>/dev/null | head -1) $(systemctl is-enabled $u.service 2>/dev/null | head -1)"; done
echo "xtpd is run from: $(sed -n 's/^ExecStart=//p' "$R/etc/systemd/system/xtpd.service" 2>/dev/null | hide)"
show /etc/xtpd/xtpd.conf; show /etc/xtpd/peers.txt; show /etc/xtpd/services.txt
echo "key file: $([ -s "$E/service.keys" ] && echo there || echo 'not there')"
echo "-- last lines of xtpd's log"; l=$(sed -n 's/^log[[:space:]]*//p' "$E/xtpd.conf" 2>/dev/null | tail -1); [ -n "$l" ] && [ -f "$R$l" ] && tail -n 5 "$R$l" | hide || echo "(none)"
echo "-- firewall lines for XTP"; for f in "nft list ruleset" "iptables-save" "firewall-cmd --list-all"; do c=${f%% *}; command -v "$c" > /dev/null 2>&1 && echo "$c: $($f 2>/dev/null | grep -E -i 'protocol 36|protocol xtp|-p 36|-p xtp|value="?(36|xtp)|62801' | hide | sed 's/^[[:space:]]*//' | sort -u | head -8 | tr '\n' ';')"; done
if [ -f "$E/xtpd.conf" ] && [ -s "$E/service.keys" ]; then s=JOINED; elif [ -d "$R/opt/rexxos/xtpd-0.1-dev3" ]; then s=INSTALLED; else s=ABSENT; fi
echo "X1 RESULT $N $s, xtpd is $(systemctl is-active xtpd.service 2>/dev/null | head -1)"
