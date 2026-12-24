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
for o in G11_A P11_A; do [ -f "$N/orders/$o.order" ]; ok "the bundle has the check order $o" $?; done
C=$(sed -n 's/^grid_service_conf=//p' "$N/etc/nodes/ed209m.conf"); miss=0; for w in $C; do grep -q -- "--conf $w " "$P/orders/G11_A_APPLY.order" || miss=1; done; ok "the layer is built with every configuration line that the node file names" $miss
# the stand-in node
mkdir -p "$W/bin" "$W/tmp" "$W/src/packages" "$W/usr/bin" "$W/mib/layers"
printf '#!/bin/sh\necho rexx 5\n' > "$W/usr/bin/rexx"
printf '#!/bin/sh\ncat %s/hostname\n' "$W" > "$W/bin/hostname"
cat > "$W/bin/systemctl" <<X
#!/bin/sh
echo "systemctl \$*" >> $W/calls
case "\$1" in cat) [ -f $W/live ];; list-units) [ -f $W/unitruns ] && echo rexxos-x;; is-active) shift; for u in "\$@"; do if [ -f $W/unitdown ]; then echo failed; else echo active; fi; done;; esac
exit \$?
X
printf '#!/bin/sh\necho "PLATFORM READY words"\n' > "$W/bin/journalctl"; printf '#!/bin/sh\nprintf 200\n' > "$W/bin/curl"
printf '#!/bin/sh\necho "QEMU 9 q35 tcg $*"\n' > "$W/qemu"
chmod +x "$W"/bin/* "$W/usr/bin/rexx" "$W/qemu"
D=$W/mk/rexxos-node-deploy-0.1-$V; mkdir -p "$D/orders" "$D/runtime"
cp -r "$N/order_run.sh" "$N/order_run.rex" "$N/src" "$D/"; cp -r "$N/runtime/oorexx" "$D/runtime/"
cat > "$D/service_layer.sh" <<X
#!/bin/sh
if [ "\$1" = needs ]; then i=1; while [ \$i -le 33 ]; do echo packages/p\$i; i=\$((i+1)); done; exit; fi
echo "LAYER /var/lib/rexxos-mi-build/layers/cornerman-dev36.cpio"
X
printf '#!/bin/sh\necho "mi_build $*" >> %s/calls\n[ -f %s/buildfails ] && exit 1\ntouch %s/mib/layers/libffi.cpio %s/mib/layers/libffi.cpio.sha256\n' "$W" "$W" "$W" "$W" > "$D/mi_build.sh"
cat > "$D/deploy.sh" <<X
#!/bin/sh
echo "deploy \$*" >> $W/calls
case "\$*" in
 *--rollback*) ln -sfn releases/ed209m-g10-1 $W/grid/current; echo rolled;;
 *--apply*) [ -f $W/applyfails ] && { echo broken; exit 1; }; case "\$*" in *ed209f*) ln -sfn releases/ed209f-g11-1 $W/grid/current;; *) ln -sfn releases/ed209m-g11-1 $W/grid/current;; esac; echo "apply: done";;
 *) echo "CHANGE install and activate release ed209m-g11-1"; [ -f $W/badplan ] && echo "CHANGE build the MI kernel"; echo "CHANGE MI image MN3-ED209M + layers cornerman-native libffi cornerman-dev36"; echo "this node adds to its configuration: mail=OUTBOX outside=LIVE outsideca=x";;
esac
exit 0
X
for o in G11_A P11_A; do printf 'ORDER %s\nSTEP 1 check one\nRUN test ! -f %s/fail1\nSTEP 7 check seven\nRUN test ! -f %s/fail7\n' "$o" "$W" "$W" > "$D/orders/$o.order"; done
mkdir -p "$W/src/packages/rexxos_node_deploy_v0.1-$V"; tar -czf "$W/src/packages/rexxos_node_deploy_v0.1-$V/rexxos-node-deploy-0.1-$V.tar.gz" -C "$W/mk" "rexxos-node-deploy-0.1-$V"
for p in oorexx_cornerman_v0.1-dev36 oorexx_api_client_v0.4.1 oorexx_work_load_units_v0.12; do mkdir "$W/src/packages/$p"; echo x > "$W/src/packages/$p/f"; done
i=1; while [ $i -le 33 ]; do mkdir "$W/src/packages/p$i"; echo x > "$W/src/packages/p$i/f"; i=$((i+1)); done
O=$W/src/packages/rexxos_node_orders_v0.1-dev2; mkdir -p "$O"; cp -r "$P/run.sh" "$P/orders" "$O/"
for f in "$O/run.sh" "$O"/orders/*.order; do
  sed -i "s|/tmp/|$W/tmp/|g; s|/root/alchemy/|$W/root/alchemy/|g; s|/root/p9b|$W/root/p9b|g; s|\([ (\"]\)/var/lib/rexxos-mi-build|\1$W/mib|g; s|\(LAYER \)$W/mib|\1/var/lib/rexxos-mi-build|; s|ls /usr/libexec/qemu-kvm|ls $W/qemu|; s|ls /usr/libexec/virtiofsd|true|; s|-gt 12000|-gt 1|; s|-gt 2500000|-gt 1|; s|EXPECT /usr/local/bin/rexx: OK|EXPECT $W/usr/bin/rexx: OK|" "$f"
done
s=$(sha256sum "$W/src/packages/rexxos_node_deploy_v0.1-$V/rexxos-node-deploy-0.1-$V.tar.gz" | cut -c1-64); sed -i "s|^SUM=.*|SUM=$s|" "$O/run.sh"
echo x > "$W/mib/layers/cornerman-native.cpio"; printf 'conf mail=OUTBOX\nconf outside=LIVE\n' > "$W/mib/layers/cornerman-dev36.manifest"
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"; ( cd "$W/src" && $G init -q && $G add -A && $G commit -qm x )
fresh() { # HOST RELEASE: a clean node
  for x in root grid etc live unitruns unitdown applyfails buildfails badplan fail1 fail7 mib/layers/libffi.cpio mib/layers/libffi.cpio.sha256; do rm -rf "${W:?}/$x"; done
  mkdir -p "$W/root" "$W/grid" "$W/etc/systemd/system" "$W/etc/grid/commissioning"; : > "$W/calls"
  echo "$1" > "$W/hostname"; [ -z "$2" ] || ln -s "releases/$2" "$W/grid/current"; [ "$1" = ed209m ] || { : > "$W/live"; sha256sum "$W/usr/bin/rexx" > "$W/root/p9b-rexx-before.txt"; }
  git clone -q --no-checkout "file://$W/src" "$W/root/alchemy"; git -C "$W/root/alchemy" sparse-checkout set $(cd "$W/src"; ls -d packages/p*); git -C "$W/root/alchemy" checkout -q main
  # the commands of the message, word for word but for the folder; the words are joined as ssh joins them
  far git -C "$W/root/alchemy" fetch -q origin
  far git -C "$W/root/alchemy" archive -o "$W/root/orders2.tar" origin/main packages/rexxos_node_orders_v0.1-dev2
  far tar -xf "$W/root/orders2.tar" -C "$W/root"
}
far() { sh -c "$*"; }     # ssh: the words are joined with blanks and a shell reads them again, so quotes are lost
go() { PATH="$W/bin:$PATH" ORDERS_ROOT="$W/root" ORDERS_REPO="$W/root/alchemy" ORDERS_GRID="$W/grid" ORDERS_ETC="$W/etc" ORDERS_SETTLE=0 ORDER_STATE="$W/state" far sh "$W/root/packages/rexxos_node_orders_v0.1-dev2/run.sh" "$1" > "$W/out" 2>&1; echo "rc=$?" >> "$W/out"; }

fresh ed209m ed209m-g10-1; go G11_A; has "G11_A passes" "RUN RESULT G11_A PASS ORDER PASS"; has "exit code 0" "rc=0"; rel "the release is g11-1" releases/ed209m-g11-1; hasnot "no rollback on a pass" "--rollback"; grep -q '^mi_build build libffi' "$W/calls"; ok "libffi is built when it is not there" $?
: > "$W/calls"; go G11_A; has "a second run only checks" "only the check order"; hasnot "a second run does not deploy" "--apply"; hasnot "a second run builds nothing" "mi_build"
fresh ed209m ed209m-g10-1; : > "$W/buildfails"; go G11_A; has "no libffi: stops at step 2" "STOP ORDER STOP AT 2"; hasnot "and applies nothing" "--apply"
fresh ed209m ed209m-g10-1; : > "$W/badplan"; go G11_A; has "a bad plan stops at step 4" "STOP ORDER STOP AT 4"; hasnot "and is not applied" "--apply"
fresh ed209m ed209m-g10-1; : > "$W/applyfails"; go G11_A; has "a deploy that fails before the switch stops" "release ed209m-g10-1 is still the current one"; hasnot "and is not rolled back to an older one" "--rollback"
fresh ed209m ed209m-g10-1; : > "$W/fail1"; go G11_A; has "a failed check 1 rolls back" "rolled back, the release now is ed209m-g10-1"; has "with exit code 1" "rc=1"
fresh ed209m ed209m-g10-1; : > "$W/fail7"; go G11_A; has "a failed check 7 keeps the release" "release ed209m-g11-1 stays"; hasnot "and does not roll back" "--rollback"
fresh ed209m ed209m-g9-2; go G11_A; has "an unexpected release stops" "nothing was changed"; hasnot "nothing deployed there" "deploy"
fresh ed209f ''; go G11_A; has "G11_A refuses another node" "not ed209m"
fresh ed209f ''; go P11_A; has "P11_A passes" "RUN RESULT P11_A PASS ORDER PASS"; rel "london1 runs g11-1" releases/ed209f-g11-1; hasnot "no unit is stopped on a pass" "systemctl stop"; [ "$(grep -c -- '--apply --only=grid --grid-keys' "$W/calls")" = 1 ]; ok "the grid step is applied once" $?
: > "$W/calls"; go P11_A; has "a second run only checks" "only the check order"; hasnot "a second run makes no keys" "--grid-keys"
fresh ed209m ed209m-g10-1; go P11_A; has "P11_A refuses another node" "not ed209f"; hasnot "nothing deployed there" "deploy"
fresh ed209f ''; rm "$W/root/p9b-rexx-before.txt"; go P11_A; has "P11_A needs P9.b first" "P9.b has not run"
fresh ed209f ''; echo "ExecStart=/bin/x $W/etc/grid/commissioning/y" > "$W/etc/systemd/system/a.service"; go P11_A; has "a unit file that names the old folder stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f ''; echo k > "$W/etc/grid/commissioning/k"; exec 7< "$W/etc/grid/commissioning/k"; go P11_A; exec 7<&-; has "a program that holds the old folder open stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f ''; sh -c "sleep 60; : $W/etc/grid/commissioning" & sp=$!; sleep 1; go P11_A; kill $sp; has "a program started with the old folder's name stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f ''; : > "$W/unitruns"; go P11_A; has "a rexxos unit that runs stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f ''; : > "$W/unitdown"; go P11_A; has "a site that is down before stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f ''; : > "$W/applyfails"; go P11_A; has "a failed install takes the grid's units down" "own units were stopped"; has "and shows the live site" "units=active active active site=200"
fresh ed209f ''; : > "$W/fail1"; go P11_A; has "a failed check of the live site takes the grid's units down" "own units were stopped"
[ "$(grep '^systemctl stop' "$W/calls")" = "systemctl stop rexxos-mi@MN1-ED209F.service rexxos-mu-queue.service rexxos-mu-l2.service" ]; ok "only the grid's own three units are stopped" $?
[ $bad = 0 ] && echo "RESULT PASS" || { echo "RESULT FAIL"; exit 1; }
