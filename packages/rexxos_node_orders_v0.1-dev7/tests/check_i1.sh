#!/bin/sh
# check_i1.sh -- keys.sh, place.sh and order I1 on stand-in nodes.  The deployer inside is the real published bundle, applied to a scratch
# root; systemctl and the other system tools are stand-ins.  Scratch keys only.  Needs ALCHEMY_REPO_ROOT.  No root needed.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 28 Dec 2026.
P=$(cd "$(dirname "$0")/.." && pwd); R=${ALCHEMY_REPO_ROOT:?}; BP=$R/packages/rexxos_node_deploy_v0.1-dev53; T=$BP/rexxos-node-deploy-0.1-dev53.tar.gz
W=$(mktemp -d) || exit 1; trap 'rm -rf "${W:?}"' EXIT; bad=0
ok() { if [ "$2" = 0 ]; then echo "PASS $1"; else echo "FAIL $1"; bad=1; sed 's/^/   | /' "$W/out" | tail -25 | cut -c1-240; fi; }
has() { grep -qF -- "$2" "$W/out"; ok "$1" $?; }
: > "$W/out"; grep -qx "SUM=$(sha256sum "$T" | cut -c1-64)" "$P/i1/install.sh"; ok "I1 pins the published bundle dev53" $?
# --- the keys: an ssh that is a folder for each node
mkdir -p "$W/pc" "$W/bin" "$W/n/ed209m/etc" "$W/n/ed209b/etc"; cat > "$W/pc/sshnode.sh" <<X
#!/bin/sh
if [ "\$1" = --transfer ]; then mkdir -p "$W/n/\$2\$(dirname "\$4")"; cp "\$3" "$W/n/\$2\$4"; exit; fi
n=\$1; shift; [ "\$1" = sudo ] && shift 2; a=''; for x in "\$@"; do case "\$x" in /*) x=$W/n/\$n\$x;; esac; a="\$a \$x"; done
PATH="$W/bin:\$PATH" KEYS_ROOT=$W/n/\$n sh -c "\$a"
X
chmod +x "$W/pc/sshnode.sh"; printf '#!/bin/sh\n[ "$1" = -u ] && { echo 0; exit; }\nexec /usr/bin/id "$@"\n' > "$W/bin/id"; chmod +x "$W/bin/id"
keys() { ( cd "$W/pc" && KEYS_DIR="$W/umikey" sh "$P/keys/keys.sh" "$@" ) > "$W/out" 2>&1; }
[ -d "$P/../rexxos_node_deploy_v0.1-dev53" ] || { mkdir -p "$W/src"; cp -r "$P" "$W/src/orders"; ln -s "$BP" "$W/src/rexxos_node_deploy_v0.1-dev53"; P=$W/src/orders; }
keys ed209x; has "another node: nothing is done" "nothing was done"
keys ed209m ed209b; has "one command makes the key and places it" "KEYS DONE: ed209m ed209b"
KM=$W/n/ed209m/etc/xtpd/service.keys; KB=$W/n/ed209b/etc/xtpd/service.keys; cmp -s "$KM" "$KB" && [ "$(stat -c %a "$KB")" = 600 ] && [ "$(stat -c %a "$W/n/ed209b/etc/xtpd")" = 700 ]; ok "the same key on both, mode 600 in a folder of mode 700" $?
S=$(cut -f5 "$KB"); [ ${#S} = 64 ] && ! grep -q "$S" "$W/out"; ok "and it was not printed" $?; [ -z "$(find "$W/n" -name 'umi-place.key')" ]; ok "no copy stays behind on a node" $?
keys ed209b; has "a second time: the same key, nothing changed" "nothing was changed"; has "and that is no error" "KEYS DONE"
printf 'newshell.ro\t1\tauthenticate\tx\tOTHER' > "$KM"; keys ed209m; has "a node with keys keeps them" "added to the keys of this node"; [ "$(grep -c . "$KM")" = 2 ] && grep -q '^newshell.ro.*OTHER$' "$KM"; ok "both lines are whole" $?
sed -i 's/^\(umi.run.ed209m.*\)...$/\1000/' "$KM"; cp "$KM" "$W/before"; keys ed209m; has "another key of that name: STOP" "is there already with another key"; cmp -s "$KM" "$W/before"; ok "and the file is as it was" $?
# --- order I1
mkdir "$W/tool"; tar -xzf "$T" -C "$W/tool" rexxos-node-deploy-0.1-dev53/tests/fixtures/fake-tool; FT=$W/tool/rexxos-node-deploy-0.1-dev53/tests/fixtures/fake-tool
for t in rpm dnf yum nft restorecon matchpathcon ldconfig hostnamectl; do ln -s "$FT" "$W/bin/$t"; done
printf '#!/bin/sh\necho ed209b\n' > "$W/bin/hostname"; printf '#!/bin/sh\necho "x via 10.0.0.1 dev e src 10.0.0.7 uid 0"\n' > "$W/bin/ip"; printf '#!/bin/sh\necho journal\n' > "$W/bin/journalctl"
printf '#!/bin/sh\n[ "$1" = passwd ] && [ -f %s/user ] || [ "$1" = group ]\n' "$W" > "$W/bin/getent"; printf '#!/bin/sh\ntouch %s/user\n' "$W" > "$W/bin/useradd"
cat > "$W/bin/stat" <<X
#!/bin/sh
case "\$2" in '%a %u') /usr/bin/stat -c '%a 0' "\$3";; *) exec /usr/bin/stat "\$@";; esac
X
cat > "$W/bin/systemctl" <<X
#!/bin/sh
echo "systemctl \$*" >> $W/calls; A=$W/active; touch \$A; for l in "\$@"; do :; done; u=\${l%.service}
up() { [ -f $W/fails-\$u ] || { grep -qx \$u \$A || echo \$u >> \$A; [ \$u != rexxos-umi-starter ] || { mkdir -p $W/root/var/lib/umi-starter; cat $W/ready > $W/root/var/lib/umi-starter/starter.log; }; }; }
case "\$1" in is-active) grep -qx "\$u" \$A && echo active || { echo inactive; exit 3; };; is-enabled) grep -qx "\$u" \$A && echo enabled || { echo disabled; exit 1; };; start|restart|enable) up;; disable|stop) grep -vx "\$u" \$A > \$A.n; mv \$A.n \$A;; show) echo 0;; esac
exit 0
X
chmod +x "$W"/bin/*
sed "s|deploy.sh\" \"\$N\"|deploy.sh\" \"\$N\" --root=$W/root|; s|\[ -c \"\$R/dev/kvm\" \]|[ -e \"\$R/dev/kvm\" ]|" "$P/i1/install.sh" > "$W/install.sh"
node() { rm -rf "$W/root" "$W/active" "$W/user" "$W"/fails-* "$W/state"; : > "$W/calls"; mkdir -p "$W/state" "$W/root/etc/systemd" "$W/root/run/systemd/system" "$W/root/var/tmp" "$W/root/var/log" "$W/root/opt" "$W/root/dev" "$W/root/proc"; mkdir -m 700 "$W/root/etc/xtpd"; : > "$W/root/dev/kvm"
  printf 'ID="ol"\nID_LIKE="fedora"\nVERSION_ID="9.6"\nPRETTY_NAME="Oracle"\n' > "$W/root/etc/os-release"; cp "$W/umikey/service.keys" "$W/root/etc/xtpd/"; printf 'MemAvailable:  600000 kB\n' > "$W/meminfo"; echo 'x INFO ready: zones UKEU TEST, guest f33 kvm' > "$W/ready"; }
i1() { I1_ROOT=$W/root I1_PROC=$W I1_WAIT=0 FAKE_STATE=$W/state NODEDEPLOY_REHEARSAL_FREE_MB=30000 NEWSHELL_RPM=$W/bin/rpm NEWSHELL_SYSTEMCTL=$W/bin/systemctl PATH="$W/bin:$PATH" sh "$W/install.sh" "${1:-ed209b}" "${2:-$T}" > "$W/out" 2>&1; echo "rc=$?" >> "$W/out"; }
none() { [ ! -e "$W/root/opt/rexxos" ] && ! grep -q 'start\|enable --now' "$W/calls"; ok "   and nothing was changed" $?; }
node; i1 ed209a; has "I1 refuses a node that Tom has not approved" "for ed209b only"; none
node; echo x > "$W/other"; i1 ed209b "$W/other"; has "another bundle stops it" "not the published bundle"; none
node; rm "$W/root/etc/xtpd/service.keys"; i1; has "no key: it says who places it" "Tom places it with keys.sh"; none
node; chmod 644 "$W/root/etc/xtpd/service.keys"; i1; has "a key file that others can read stops it" "I1 RESULT ed209b STOP"; none
node; rm "$W/root/dev/kvm"; i1; has "no KVM stops it" "no /dev/kvm"; none
node; printf 'MemAvailable:  300000 kB\n' > "$W/meminfo"; i1; has "too little memory stops it" "450 are needed"; none
node; i1; has "I1 passes on a node with nothing but the key" "I1 RESULT ed209b PASS"; has "with exit code 0" "rc=0"; ! grep -qF "$S" "$W/out" && ! grep -q '[0-9]\.[0-9]*\.[0-9]*\.[0-9]*[0-9]' "$W/out"; ok "it shows no key and no address" $?
[ "$(sort "$W/active" | tr '\n' ' ')" = "rexxos-umi-starter xtpd " ] && ! grep -Eq 'firewall|rexxos-mu|sshd' "$W/calls"; ok "two units run, and no other unit was touched" $?
cmp -s "$W/root/etc/xtpd/service.keys" "$W/umikey/service.keys"; ok "the key file is as Tom placed it" $?
i1; has "a second run passes and changes nothing" "I1 RESULT ed209b PASS"
node; echo 'x INFO ready: zones UKEU TEST, guest f33 tcg' > "$W/ready"; i1; has "a starter without KVM: STOP" "not ready with KVM"; [ ! -s "$W/active" ]; ok "   and the units are stopped again" $?
node; : > "$W/fails-rexxos-umi-starter"; i1; has "a starter that does not run: STOP" "I1 RESULT ed209b STOP"; [ ! -s "$W/active" ]; ok "   and xtpd is stopped again too" $?
[ $bad = 0 ] && echo "RESULT PASS" || { echo "RESULT FAIL"; exit 1; }
