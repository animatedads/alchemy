#!/bin/sh
# check.sh -- run.sh on stand-in nodes: real git, the real order runner, false deploy.sh, mi_build.sh, systemctl, journalctl, curl, hostname.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.  Needs ALCHEMY_REPO_ROOT.
P=$(cd "$(dirname "$0")/.." && pwd); R=${ALCHEMY_REPO_ROOT:?}; W=$(mktemp -d) || exit 1; trap 'rm -rf "${W:?}"' EXIT; bad=0; V=dev45
ok() { if [ "$2" = 0 ]; then echo "PASS $1"; else echo "FAIL $1"; bad=1; sed 's/^/   | /' "$W/out" | tail -30 | cut -c1-240; fi; }
has() { grep -qF -- "$2" "$W/out"; ok "$1" $?; }
hasnot() { ! grep -qF -- "$2" "$W/calls"; ok "$1" $?; }
rel() { [ "$(readlink "$W/grid/current" 2>/dev/null)" = "$2" ]; ok "$1" $?; }
: > "$W/out"
TGZ=$R/packages/rexxos_node_deploy_v0.1-$V/rexxos-node-deploy-0.1-$V.tar.gz
s=$(sha256sum "$TGZ" | cut -c1-64); grep -qx "SUM=$s" "$P/run.sh"; ok "run.sh pins the published bundle $V" $?
mkdir "$W/real"; tar -xzf "$TGZ" -C "$W/real"; N=$W/real/rexxos-node-deploy-0.1-$V
for o in P11_A; do [ -f "$N/orders/$o.order" ]; ok "the bundle has the check order $o" $?; done
# the stand-in node
mkdir -p "$W/bin" "$W/tmp" "$W/proc/1" "$W/proc/2"; ln -s /usr/libexec/qemu-kvm "$W/proc/2/exe"; printf "qemu-kvm\\0-kernel\\0/other/vm" > "$W/proc/2/cmdline"
mkdir -p "$W/tmp" "$W/src/packages" "$W/usr/bin" "$W/mib/layers"
printf '#!/bin/sh\necho rexx 5\n' > "$W/usr/bin/rexx"
printf '#!/bin/sh\ncat %s/hostname\n' "$W" > "$W/bin/hostname"
cat > "$W/bin/systemctl" <<X
#!/bin/sh
echo "systemctl \$*" >> $W/calls
case "\$1" in cat) [ -f $W/live ];; list-units) [ -f $W/unitruns ] && echo rexxos-x;; list-unit-files) [ -f $W/unitenabled ] && echo rexxos-y;; is-active) shift; for u in "\$@"; do if [ -f $W/unitdown ]; then echo failed; else echo active; fi; done;; esac
exit \$?
X
printf '#!/bin/sh\necho "PLATFORM READY words"\n' > "$W/bin/journalctl"; printf '#!/bin/sh\nprintf 200\n' > "$W/bin/curl"
printf '#!/bin/sh\necho "-runas user"\necho "-run-with [,user=x]"\necho "-sandbox on"\necho "q35 tcg"\n' > "$W/qemu"
chmod +x "$W"/bin/* "$W/usr/bin/rexx" "$W/qemu"
D=$W/mk/rexxos-node-deploy-0.1-$V; mkdir -p "$D/orders" "$D/runtime"
cp -r "$N/order_run.sh" "$N/order_run.rex" "$N/src" "$D/"; cp -r "$N/runtime/oorexx" "$D/runtime/"
cat > "$D/service_layer.sh" <<X
#!/bin/sh
case "\$*" in *needs*mail*) echo "service_layer \$*" >> $W/calls; echo packages/p1; echo packages/p2; exit;; *build*mail*) echo "LAYER /var/lib/rexxos-mi-build/layers/mail-dev2.cpio"; exit;; esac
if [ "\$1" = needs ]; then i=1; while [ \$i -le 33 ]; do echo packages/p\$i; i=\$((i+1)); done; exit; fi
echo "LAYER /var/lib/rexxos-mi-build/layers/cornerman-dev36.cpio"
X
printf '#!/bin/sh\necho "mi_build $*" >> %s/calls\n[ -f %s/buildfails ] && exit 1\ntouch %s/mib/layers/$2.cpio %s/mib/layers/$2.cpio.sha256\n' "$W" "$W" "$W" "$W" > "$D/mi_build.sh"
cat > "$D/deploy.sh" <<X
#!/bin/sh
echo "deploy \$*" >> $W/calls
case "\$*" in
 *ed209f*--rollback*) ln -sfn releases/ed209f-g11-1 $W/grid/current; echo rolled;;
 *--rollback*) ln -sfn releases/ed209m-g10-1 $W/grid/current; echo rolled;;
 *--apply*) [ -f $W/applyfails ] && { echo broken; exit 1; }; case "\$*" in *ed209f*) ln -sfn releases/ed209f-g11-1 $W/grid/current;; *) ln -sfn releases/ed209m-g12-1 $W/grid/current;; esac; echo "apply: done";;
 *ed209f*) echo "CHANGE install and activate release ed209f-g11-1"; [ -f $W/badplan ] && echo "CHANGE build the MI kernel"; echo "CHANGE MI image MN1-ED209F + layers cornerman-native libffi mail-dev2";;
 *) echo "CHANGE install and activate release ed209m-g12-1"; [ -f $W/badplan ] && echo "CHANGE build the MI kernel"; echo "CHANGE MI image MN3-ED209M + layers cornerman-native libffi cornerman-dev36"; echo "this node adds to its configuration: mail=OUTBOX outside=LIVE outsideca=x"; for u in 1 2 3; do echo "CHANGE system user rexxos-mi\$u for the QEMU"; done;;
esac
exit 0
X
for o in P11_A; do printf 'ORDER %s\nSTEP 1 check one\nRUN test ! -f %s/fail1\nSTEP 7 check seven\nRUN test ! -f %s/fail7\n' "$o" "$W" "$W" > "$D/orders/$o.order"; done
mkdir -p "$W/src/packages/rexxos_node_deploy_v0.1-$V"; tar -czf "$W/src/packages/rexxos_node_deploy_v0.1-$V/rexxos-node-deploy-0.1-$V.tar.gz" -C "$W/mk" "rexxos-node-deploy-0.1-$V"
for p in oorexx_imap_v0.1-dev23 oorexx_smtp_secure_stack_v0.1-dev9.2 oorexx_cornerman_v0.1-dev36 oorexx_api_client_v0.4.1 oorexx_work_load_units_v0.12; do mkdir "$W/src/packages/$p"; echo x > "$W/src/packages/$p/f"; done
i=1; while [ $i -le 33 ]; do mkdir "$W/src/packages/p$i"; echo x > "$W/src/packages/p$i/f"; i=$((i+1)); done
O=$W/src/packages/rexxos_node_orders_v0.1-dev2.1; mkdir -p "$O"; cp -r "$P/run.sh" "$P/orders" "$O/"
for f in "$O/run.sh" "$O"/orders/*.order; do
  sed -i "s|/tmp/|$W/tmp/|g; s|/root/alchemy/|$W/root/alchemy/|g; s|/root/p9b|$W/root/p9b|g; s|\([ (\"]\)/var/lib/rexxos-mi-build|\1$W/mib|g; s|\(LAYER \)$W/mib|\1/var/lib/rexxos-mi-build|; s|ls /usr/libexec/qemu-kvm|ls $W/qemu|; s|ls /usr/bin/setpriv /usr/sbin/useradd /usr/libexec/virtiofsd|printf \"1\\\\n2\\\\n3\\\\n\"|; s|/usr/libexec/qemu-kvm|$W/qemu|g; s|-gt 12000|-gt 1|; s|-gt 2500000|-gt 1|; s|EXPECT /usr/local/bin/rexx: OK|EXPECT $W/usr/bin/rexx: OK|" "$f"
done
s=$(sha256sum "$W/src/packages/rexxos_node_deploy_v0.1-$V/rexxos-node-deploy-0.1-$V.tar.gz" | cut -c1-64); sed -i "s|^SUM=.*|SUM=$s|" "$O/run.sh"
echo x > "$W/mib/layers/cornerman-native.cpio"; printf 'conf mail=OUTBOX\nconf outside=LIVE\n' > "$W/mib/layers/cornerman-dev36.manifest"
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"; ( cd "$W/src" && $G init -q && $G add -A && $G commit -qm x )
fresh() { # HOST RELEASE: a clean node
  for x in root grid etc live unitenabled unitruns unitdown applyfails buildfails badplan fail1 fail7 mib/layers/libffi.cpio mib/layers/libffi.cpio.sha256 mib/layers/cornerman-native.cpio mib/layers/cornerman-native.cpio.sha256; do rm -rf "${W:?}/$x"; done
  mkdir -p "$W/root" "$W/grid" "$W/etc/systemd/system" "$W/etc/grid/commissioning"; : > "$W/calls"
  echo "$1" > "$W/hostname"; [ -z "$2" ] || ln -s "releases/$2" "$W/grid/current"; [ "$1" = ed209m ] && echo x > "$W/mib/layers/cornerman-native.cpio"; [ "$1" = ed209m ] || { : > "$W/live"; sha256sum "$W/usr/bin/rexx" > "$W/root/p9b-rexx-before.txt"; }
  git clone -q --no-checkout "file://$W/src" "$W/root/alchemy"; git -C "$W/root/alchemy" sparse-checkout set $(cd "$W/src"; ls -d packages/p*); git -C "$W/root/alchemy" checkout -q main
  # the commands of the message, word for word but for the folder; the words are joined as ssh joins them
  far git -C "$W/root/alchemy" fetch -q origin
  far git -C "$W/root/alchemy" archive -o "$W/root/orders2.tar" origin/main packages/rexxos_node_orders_v0.1-dev2.1
  far tar -xf "$W/root/orders2.tar" -C "$W/root"
}
far() { sh -c "$*"; }     # ssh: the words are joined with blanks and a shell reads them again, so quotes are lost
go() { PATH="$W/bin:$PATH" ORDERS_ROOT="$W/root" ORDERS_REPO="$W/root/alchemy" ORDERS_GRID="$W/grid" ORDERS_ETC="$W/etc" ORDERS_SETTLE=0 ORDERS_PROC="$W/proc" ORDER_STATE="$W/state" far sh "$W/root/packages/rexxos_node_orders_v0.1-dev2.1/run.sh" "$1" > "$W/out" 2>&1; echo "rc=$?" >> "$W/out"; }

OLDREL=ed209f-rto2-smoke-20261022
fresh ed209f $OLDREL; echo "ExecStart=/x $W/etc/grid/commissioning" > "$W/etc/systemd/system/rexxos-mu-queue.service"; go P11_B; has "P11_B passes over the idle smoke release and its own old unit files" "RUN RESULT P11_B PASS ORDER PASS"; rel "london1 runs g11-1" releases/ed209f-g11-1; hasnot "no unit is stopped on a pass" "systemctl stop"; [ "$(grep -c -- '--apply --only=grid --grid-keys' "$W/calls")" = 1 ]; ok "the grid step is applied once" $?
: > "$W/calls"; go P11_B; has "a second run only checks" "only the check order"; hasnot "a second run makes no keys" "--grid-keys"
fresh ed209f ''; go P11_B; has "P11_B passes on a node with no release too" "RUN RESULT P11_B PASS"
fresh ed209f ed209f-other; go P11_B; has "an unknown release stops it" "nothing was changed"; hasnot "nothing deployed" "deploy"
fresh ed209f $OLDREL; : > "$W/unitruns"; go P11_B; has "a grid unit that runs stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f $OLDREL; printf 'qemu-kvm\0-kernel\0/var/lib/rexxos/k' > "$W/proc/2/cmdline"; go P11_B; printf 'qemu-kvm\0/other/vm' > "$W/proc/2/cmdline"; has "a QEMU of the grid that runs with no unit stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f $OLDREL; : > "$W/unitenabled"; go P11_B; has "a grid unit that is enabled stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f $OLDREL; echo "ExecStart=/x $W/etc/grid/commissioning" > "$W/etc/systemd/system/other.service"; go P11_B; has "another program's unit file that names the old folder stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f $OLDREL; echo k > "$W/etc/grid/commissioning/k"; exec 7< "$W/etc/grid/commissioning/k"; go P11_B; exec 7<&-; has "a program that holds the old folder open stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f $OLDREL; : > "$W/unitdown"; go P11_B; has "a site that is down before stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f $OLDREL; : > "$W/applyfails"; go P11_B; has "a failed install takes the grid's units down" "own units were stopped"; rel "and the old release is as it was" releases/$OLDREL
fresh ed209f $OLDREL; : > "$W/fail1"; go P11_B; has "a failed check takes the grid's units down" "own units were stopped"; rel "and puts the old release back" releases/$OLDREL
[ "$(grep '^systemctl stop' "$W/calls")" = "systemctl stop rexxos-mi@MN1-ED209F.service rexxos-mu-queue.service rexxos-mu-l2.service" ]; ok "only the grid's own three units are stopped" $?
[ $bad = 0 ] && echo "RESULT PASS" || { echo "RESULT FAIL"; exit 1; }
