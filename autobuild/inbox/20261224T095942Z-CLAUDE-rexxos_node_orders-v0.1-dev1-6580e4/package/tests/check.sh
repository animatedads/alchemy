#!/bin/sh
# check.sh -- run.sh on a stand-in node: real git, the real order runner, false deploy.sh, systemctl, journalctl, curl, hostname.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.  Needs ALCHEMY_REPO_ROOT.
P=$(cd "$(dirname "$0")/.." && pwd); R=${ALCHEMY_REPO_ROOT:?}; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; bad=0
ok() { if [ "$2" = 0 ]; then echo "PASS $1"; else echo "FAIL $1"; bad=1; sed 's/^/   | /' "$W/out" | tail -40; fi; }
has() { grep -qF -- "$2" "$W/out"; ok "$1" $?; }
hasnot() { ! grep -qF -- "$2" "$W/calls"; ok "$1" $?; }
# the pinned bundles are the published ones
for v in dev40 dev44; do
  s=$(sha256sum "$R/packages/rexxos_node_deploy_v0.1-$v/rexxos-node-deploy-0.1-$v.tar.gz" | cut -c1-64)
  grep -q "bundle $v $s" "$P/run.sh"; ok "run.sh pins the published bundle $v" $?
done
mkdir "$W/real"; tar -xzf "$R/packages/rexxos_node_deploy_v0.1-dev44/rexxos-node-deploy-0.1-dev44.tar.gz" -C "$W/real"; N=$W/real/rexxos-node-deploy-0.1-dev44
tar -xzf "$R/packages/rexxos_node_deploy_v0.1-dev40/rexxos-node-deploy-0.1-dev40.tar.gz" -C "$W/real"
cmp -s "$N/order_run.rex" "$W/real/rexxos-node-deploy-0.1-dev40/order_run.rex"; ok "both bundles have the same order runner" $?
# the stand-in node
mkdir -p "$W/bin" "$W/tmp" "$W/src/packages" "$W/etc/ld.so.conf.d" "$W/usr/bin" "$W/mib/layers"
echo '#!/bin/sh
echo rexx 5' > "$W/usr/bin/rexx"; chmod +x "$W/usr/bin/rexx"
cat > "$W/bin/hostname" <<X
#!/bin/sh
cat $W/hostname
X
cat > "$W/bin/systemctl" <<X
#!/bin/sh
echo "systemctl \$*" >> $W/calls
case "\$1" in cat) [ -f $W/live ];; is-active) shift; for u in "\$@"; do if [ -f $W/unitdown ]; then echo failed; else echo active; fi; done;; esac
X
printf '#!/bin/sh\necho "PLATFORM READY words"\n' > "$W/bin/journalctl"
printf '#!/bin/sh\nprintf 200\n' > "$W/bin/curl"
chmod +x "$W"/bin/*
for v in dev40 dev44; do
  D=$W/mk/rexxos-node-deploy-0.1-$v; mkdir -p "$D/orders" "$D/runtime"
  cp -r "$N/order_run.sh" "$N/order_run.rex" "$N/src" "$D/"; cp -r "$N/runtime/oorexx" "$D/runtime/"
  cat > "$D/service_layer.sh" <<X
#!/bin/sh
if [ "\$1" = needs ]; then i=1; while [ \$i -le 31 ]; do echo packages/p\$i; i=\$((i+1)); done; exit; fi
echo "LAYER /var/lib/rexxos-mi-build/layers/cornerman-dev29.cpio"
X
  cat > "$D/deploy.sh" <<X
#!/bin/sh
echo "deploy \$*" >> $W/calls
case "\$*" in
 *--rollback*) ln -sfn releases/ed209m-g9-2 $W/grid/current; echo rolled;;
 *--apply*grid*) [ -f $W/applyfails ] && { echo broken; exit 1; }; ln -sfn releases/ed209m-g10-1 $W/grid/current; echo applied;;
 *--apply*) [ -f $W/applyfails ] && { echo broken; exit 1; }; echo applied;;
 *ed209f*) echo "mode PLAN"; echo "bundled portable ooRexx runs here"; echo "NOTE ooRexx is private to the grid here: library path"; case "\$*" in *grid*) echo "STOP no keys";; esac;;
 *) echo "CHANGE install and activate release ed209m-g10-1"; [ -f $W/badplan ] && echo "CHANGE build the MI kernel"; echo "CHANGE MI image MN3-ED209M + layers cornerman-native cornerman-dev29"; echo "this node adds to its configuration: mail=OUTBOX";;
esac
exit 0
X
  printf 'ORDER G10_A\nSTEP 1 check one\nRUN test ! -f %s/fail1\nSTEP 7 check seven\nRUN test ! -f %s/fail7\n' "$W" "$W" > "$D/orders/G10_A.order"
  mkdir -p "$W/src/packages/rexxos_node_deploy_v0.1-$v"
  tar -czf "$W/src/packages/rexxos_node_deploy_v0.1-$v/rexxos-node-deploy-0.1-$v.tar.gz" -C "$W/mk" "rexxos-node-deploy-0.1-$v"
done
mkdir -p "$W/src/packages/oorexx_cornerman_v0.1-dev29"; echo x > "$W/src/packages/oorexx_cornerman_v0.1-dev29/f"
i=1; while [ $i -le 31 ]; do mkdir "$W/src/packages/p$i"; echo x > "$W/src/packages/p$i/f"; i=$((i+1)); done
# this package, with the stand-in's paths and hashes, goes into the stand-in's git too
O=$W/src/packages/rexxos_node_orders_v0.1-dev1; mkdir -p "$O"; cp -r "$P/run.sh" "$P/orders" "$O/"
for f in "$O/run.sh" "$O"/orders/*.order; do
  sed -i "s|/tmp/|$W/tmp/|g; s|/root/alchemy/|$W/root/alchemy/|g; s|/root/p9b|$W/root/p9b|g; s|ls /var/lib/rexxos-mi-build|ls $W/mib|; s|\" /var/lib/rexxos-mi-build|\" $W/mib|; s|/etc/ld.so.conf.d|$W/etc/ld.so.conf.d|g; s|/usr/local/bin/rexx |$W/usr/bin/rexx |g" "$f"
done
sed -i "s|EXPECT /usr/local/bin/rexx: OK|EXPECT $W/usr/bin/rexx: OK|" "$O/orders/P9_B_AFTER.order"
for v in dev40 dev44; do s=$(sha256sum "$W/src/packages/rexxos_node_deploy_v0.1-$v/rexxos-node-deploy-0.1-$v.tar.gz" | cut -c1-64); sed -i "s|bundle $v [0-9a-f]*|bundle $v $s|" "$O/run.sh"; done
echo x > "$W/mib/layers/cornerman-native.cpio"; echo "conf mail=OUTBOX" > "$W/mib/layers/cornerman-dev29.manifest"
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"
( cd "$W/src" && $G init -q && $G add -A && $G commit -qm x )
fresh() { # HOST RELEASE: a clean node
  rm -rf "$W/root" "$W/grid" "$W/live" "$W/unitdown" "$W/applyfails" "$W/badplan" "$W/fail1" "$W/fail7"; mkdir -p "$W/root" "$W/grid"; : > "$W/calls"
  echo "$1" > "$W/hostname"; ln -s "releases/$2" "$W/grid/current"; [ "$1" = ed209m ] || : > "$W/live"
  git clone -q --no-checkout "file://$W/src" "$W/root/alchemy"; git -C "$W/root/alchemy" sparse-checkout set $(cd "$W/src"; ls -d packages/p*) ; git -C "$W/root/alchemy" checkout -q main
  # the three commands of the message, word for word but for /root; the words are joined as ssh joins them
  far git -C "$W/root/alchemy" fetch -q origin
  far git -C "$W/root/alchemy" archive -o "$W/root/orders1.tar" origin/main packages/rexxos_node_orders_v0.1-dev1
  far tar -xf "$W/root/orders1.tar" -C "$W/root"
}
far() { sh -c "$*"; }     # ssh: the words are joined with blanks and a shell reads them again, so quotes are lost
go() { PATH="$W/bin:$PATH" ORDERS_ROOT="$W/root" ORDERS_REPO="$W/root/alchemy" ORDERS_GRID="$W/grid" ORDERS_SETTLE=0 ORDER_STATE="$W/state" far sh "$W/root/packages/rexxos_node_orders_v0.1-dev1/run.sh" "$1" > "$W/out" 2>&1; echo "rc=$?" >> "$W/out"; }

fresh ed209m ed209m-g9-2; go G10_A
has "G10_A passes" "RUN RESULT G10_A PASS ORDER PASS"; has "G10_A exit code 0" "rc=0"; [ "$(readlink "$W/grid/current")" = releases/ed209m-g10-1 ]; ok "the release is g10-1" $?; hasnot "no rollback on a pass" "--rollback"
: > "$W/calls"; go G10_A; has "a second run only checks" "only the check order"; hasnot "a second run does not deploy" "--apply"
fresh ed209m ed209m-g9-2; : > "$W/badplan"; go G10_A
has "a bad plan stops at step 3" "STOP ORDER STOP AT 3"; hasnot "a bad plan is not applied" "--apply"
fresh ed209m ed209m-g9-2; : > "$W/applyfails"; go G10_A
has "a deploy that fails before the switch stops" "release ed209m-g9-2 is still the current one"; hasnot "and is not rolled back to an older one" "--rollback"
fresh ed209m ed209m-g9-2; : > "$W/fail1"; go G10_A
has "a failed check 1 rolls back" "rolled back, the release now is ed209m-g9-2"; has "with exit code 1" "rc=1"; has "the MIs' own words are kept" "== MN3-ED209M"
fresh ed209m ed209m-g9-2; : > "$W/fail7"; go G10_A
has "a failed check 7 keeps the release" "release ed209m-g10-1 stays"; hasnot "check 7 does not roll back" "--rollback"
fresh ed209m ed209m-g9-1; go G10_A; has "an unexpected release stops" "nothing was changed"; hasnot "nothing deployed there" "deploy"
fresh ed209f x; go G10_A; has "G10_A refuses another node" "not ed209m"
fresh ed209f x; go P9_B
has "P9_B passes" "RUN RESULT P9_B PASS ORDER PASS"; has "the plan is shown" "mode PLAN"
! grep -E -- '--apply.*(grid|keys)|(grid|keys).*--apply' "$W/calls" >/dev/null; ok "P9_B never applies the grid or the keys" $?
fresh ed209m ed209m-g9-2; go P9_B; has "P9_B refuses another node" "not ed209f"; hasnot "nothing deployed there" "deploy"
fresh ed209f x; : > "$W/unitdown"; go P9_B; has "a site that is down before stops the order" "nothing was installed"; hasnot "nothing applied" "--apply"
fresh ed209f x; : > "$W/applyfails"; go P9_B; has "a failed install still checks the live site" "order file P9_B_AFTER"; has "and says the site is as it was" "the live site is as it was"
[ $bad = 0 ] && echo "RESULT PASS" || { echo "RESULT FAIL"; exit 1; }
