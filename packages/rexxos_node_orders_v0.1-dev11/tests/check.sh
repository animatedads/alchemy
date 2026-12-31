#!/bin/sh
# check.sh -- run.sh on stand-in nodes: real git, the real order runner, false deploy.sh, mi_build.sh, systemctl, journalctl, curl, hostname.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.  Needs ALCHEMY_REPO_ROOT.
P=$(cd "$(dirname "$0")/.." && pwd); R=${ALCHEMY_REPO_ROOT:?}; W=$(mktemp -d) || exit 1; trap 'rm -rf "${W:?}"' EXIT; bad=0; V=dev60
ok() { if [ "$2" = 0 ]; then echo "PASS $1"; else echo "FAIL $1"; bad=1; sed 's/^/   | /' "$W/out" | tail -30 | cut -c1-240; fi; }
has() { grep -qF -- "$2" "$W/out"; ok "$1" $?; }
hasnot() { ! grep -qF -- "$2" "$W/calls"; ok "$1" $?; }
rel() { [ "$(readlink "$W/grid/current" 2>/dev/null)" = "$2" ]; ok "$1" $?; }
: > "$W/out"
TGZ=$R/packages/rexxos_node_deploy_v0.1-$V/rexxos-node-deploy-0.1-$V.tar.gz
grep -qx "SUM55=$(sha256sum "$R/packages/rexxos_node_deploy_v0.1-dev55/rexxos-node-deploy-0.1-dev55.tar.gz" | cut -c1-64)" "$P/run.sh"; ok "run.sh pins the published bundle dev55" $?
s=$(sha256sum "$TGZ" | cut -c1-64); grep -qx "SUM=$s" "$P/run.sh"; ok "run.sh pins the published bundle $V" $?
grep -qx "SUM48=$(sha256sum "$R/packages/rexxos_node_deploy_v0.1-dev48/rexxos-node-deploy-0.1-dev48.tar.gz" | cut -c1-64)" "$P/run.sh"; ok "run.sh pins the published bundle dev48" $?
mkdir "$W/real"; tar -xzf "$TGZ" -C "$W/real"; N=$W/real/rexxos-node-deploy-0.1-$V
[ -f "$N/orders/P12_A.order" ]; ok "the bundle has the check order P12_A" $?
T59=$R/packages/rexxos_node_deploy_v0.1-dev59/rexxos-node-deploy-0.1-dev59.tar.gz; grep -qx "SUM59=$(sha256sum "$T59" | cut -c1-64)" "$P/run.sh"; ok "run.sh pins the published bundle dev59" $?
tar -xzf "$T59" -C "$W/real" rexxos-node-deploy-0.1-dev59/etc rexxos-node-deploy-0.1-dev59/orders; N59=$W/real/rexxos-node-deploy-0.1-dev59; [ -f "$N59/orders/G13_A.order" ]; ok "the bundle has the check order G13_A" $?
C=$(sed -n 's/^grid_service_conf=//p' "$N59/etc/nodes/ed209m.conf"); miss=0; for w in $C; do grep -q -- "--conf $w " "$P/orders/G13_A_APPLY.order" || miss=1; done; ok "the layer is built with every configuration line that the node file names" $miss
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
echo "LAYER /var/lib/rexxos-mi-build/layers/cornerman-dev45.cpio"
X
printf '#!/bin/sh\necho "mi_build $*" >> %s/calls\n[ -f %s/buildfails ] && exit 1\ntouch %s/mib/layers/$2.cpio %s/mib/layers/$2.cpio.sha256\n' "$W" "$W" "$W" "$W" > "$D/mi_build.sh"
cat > "$D/deploy.sh" <<X
#!/bin/sh
echo "deploy \$*" >> $W/calls
case "\$*" in
 *ed209f*--rollback*) ln -sfn releases/ed209f-g13-1 $W/grid/current; echo rolled;;
 *--rollback*) ln -sfn releases/ed209m-g10-1 $W/grid/current; echo rolled;;
 *--apply*) [ -f $W/applyfails ] && { echo broken; exit 1; }; case "\$*" in *ed209f*) ln -sfn releases/ed209f-m13-1 $W/grid/current;; *) ln -sfn releases/ed209m-g13-1 $W/grid/current;; esac; echo "apply: done";;
 *ed209f*) echo "CHANGE install and activate release ed209f-m13-1"; [ -f $W/badplan ] && echo "CHANGE build the MI kernel"; echo "CHANGE MI image MN1-ED209F + layers cornerman-native libffi mail-dev2";;
 *) echo "CHANGE install and activate release ed209m-g13-1"; [ -f $W/badplan ] && echo "CHANGE build the MI kernel"; echo "CHANGE MI image MN3-ED209M + layers cornerman-native libffi cornerman-dev45"; echo "this node adds to its configuration: mail=OUTBOX outsideca=x"; for u in 1 2 3; do echo "CHANGE system user rexxos-mi\$u for the QEMU"; done;;
esac
exit 0
X
for o in G13_A P12_A; do printf 'ORDER %s\nSTEP 1 check one\nRUN test ! -f %s/fail1\nSTEP 7 check seven\nRUN test ! -f %s/fail7\n' "$o" "$W" "$W" > "$D/orders/$o.order"; done
mkdir -p "$W/src/packages/rexxos_node_deploy_v0.1-$V"; tar -czf "$W/src/packages/rexxos_node_deploy_v0.1-$V/rexxos-node-deploy-0.1-$V.tar.gz" -C "$W/mk" "rexxos-node-deploy-0.1-$V"
D5=$W/mk/rexxos-node-deploy-0.1-dev55; cp -r "$D" "$D5"; mkdir -p "$D5/examples" "$D5/etc/nodes"; tar -xzOf "$R/packages/rexxos_node_deploy_v0.1-dev55/rexxos-node-deploy-0.1-dev55.tar.gz" rexxos-node-deploy-0.1-dev55/examples/ed209f-grid-only.conf > "$D5/examples/ed209f-grid-only.conf"; echo mail > "$D5/etc/nodes/ed209f.conf"; sed -i 's/ed209f-m13-1/ed209f-g13-1/g' "$D5/deploy.sh"; sed 's/ORDER P12_A/ORDER P11_C/' "$D/orders/P12_A.order" > "$D5/orders/P11_C.order"
D59=$W/mk/rexxos-node-deploy-0.1-dev59; cp -r "$D" "$D59"; mkdir -p "$W/src/packages/rexxos_node_deploy_v0.1-dev59"; tar -czf "$W/src/packages/rexxos_node_deploy_v0.1-dev59/rexxos-node-deploy-0.1-dev59.tar.gz" -C "$W/mk" rexxos-node-deploy-0.1-dev59
mkdir -p "$W/src/packages/rexxos_node_deploy_v0.1-dev55"; tar -czf "$W/src/packages/rexxos_node_deploy_v0.1-dev55/rexxos-node-deploy-0.1-dev55.tar.gz" -C "$W/mk" rexxos-node-deploy-0.1-dev55
# U1: the real starter kit in a false bundle dev48; systemd-run runs it here as this user, or gives a prepared answer
D8=$W/mk/rexxos-node-deploy-0.1-dev48; mkdir -p "$D8/umistarter" "$W/src/packages/rexxos_node_deploy_v0.1-dev48"
tar -xzf "$R/packages/rexxos_node_deploy_v0.1-dev48/rexxos-node-deploy-0.1-dev48.tar.gz" -C "$W/real" rexxos-node-deploy-0.1-dev48/umistarter
cp "$W/real/rexxos-node-deploy-0.1-dev48/umistarter/umi-starter-kit.tar.gz" "$D8/umistarter/"
tar -czf "$W/src/packages/rexxos_node_deploy_v0.1-dev48/rexxos-node-deploy-0.1-dev48.tar.gz" -C "$W/mk" rexxos-node-deploy-0.1-dev48
# As EL9 with SELinux has it: a descriptor is not handed over (--pipe fails), and the program's output goes to the journal.
cat > "$W/bin/systemd-run" <<X
#!/bin/sh
echo "systemd-run \$*" >> $W/calls
case " \$* " in *" --pipe "*) echo "Failed to start transient service unit: Remote peer disconnected" >&2; exit 1;; esac
if [ -f $W/u1says ]; then cat $W/u1says > $W/journal; exit; fi
while [ "\$1" != /bin/sh ]; do shift; done
TMPDIR=$W/tmp UMI_REXX=\$([ -d $W/opt2/rexxos-umi-check/oorexx ] && echo $W/opt2/rexxos-umi-check/oorexx || echo $N/runtime/oorexx) UMI_ACCEL=tcg "\$@" > $W/journal 2>&1
X
cat > "$W/bin/journalctl" <<X
#!/bin/sh
case "\$*" in *rexxos-umi-check-*) cat $W/journal;; *--sync*) ;; *) echo "PLATFORM READY words";; esac
X
chmod +x "$W/bin/journalctl"
chmod +x "$W/bin/systemd-run"; printf 'MemAvailable:  900000 kB\n' > "$W/proc/meminfo"; echo "0.1 0.2 0.3 1/2 3" > "$W/proc/loadavg"
for p in oorexx_imap_v0.1-dev23 oorexx_smtp_secure_stack_v0.1-dev9.2 oorexx_cornerman_v0.1-dev45 oorexx_api_client_v0.4.1 oorexx_work_load_units_v0.12 oorexx_queue_fabric_v0.9-dev15; do mkdir "$W/src/packages/$p"; echo x > "$W/src/packages/$p/f"; done
i=1; while [ $i -le 33 ]; do mkdir "$W/src/packages/p$i"; echo x > "$W/src/packages/p$i/f"; i=$((i+1)); done
O=$W/src/packages/rexxos_node_orders_v0.1-dev5; mkdir -p "$O"; cp -r "$P/run.sh" "$P/orders" "$O/"
for f in "$O/run.sh" "$O"/orders/*.order; do
  sed -i "s|/tmp/|$W/tmp/|g; s|/root/alchemy/|$W/root/alchemy/|g; s|/root/p9b|$W/root/p9b|g; s|\([ (\"]\)/var/lib/rexxos-mi-build|\1$W/mib|g; s|\(LAYER \)$W/mib|\1/var/lib/rexxos-mi-build|; s|ls /usr/libexec/qemu-kvm|ls $W/qemu|; s|ls /usr/bin/setpriv /usr/sbin/useradd /usr/libexec/virtiofsd|printf \"1\\\\n2\\\\n3\\\\n\"|; s|/usr/libexec/qemu-kvm|$W/qemu|g; s|-gt 12000|-gt 1|; s|-gt 2500000|-gt 1|; s|EXPECT /usr/local/bin/rexx: OK|EXPECT $W/usr/bin/rexx: OK|" "$f"
done
s=$(sha256sum "$W/src/packages/rexxos_node_deploy_v0.1-$V/rexxos-node-deploy-0.1-$V.tar.gz" | cut -c1-64); sed -i "s|^SUM=.*|SUM=$s|" "$O/run.sh"
s=$(sha256sum "$W/src/packages/rexxos_node_deploy_v0.1-dev59/rexxos-node-deploy-0.1-dev59.tar.gz" | cut -c1-64); sed -i "s|^SUM59=.*|SUM59=$s|" "$O/run.sh"
s=$(sha256sum "$W/src/packages/rexxos_node_deploy_v0.1-dev55/rexxos-node-deploy-0.1-dev55.tar.gz" | cut -c1-64); sed -i "s|^SUM55=.*|SUM55=$s|" "$O/run.sh"
s=$(sha256sum "$W/src/packages/rexxos_node_deploy_v0.1-dev48/rexxos-node-deploy-0.1-dev48.tar.gz" | cut -c1-64); sed -i "s|^SUM48=.*|SUM48=$s|" "$O/run.sh"
echo x > "$W/mib/layers/cornerman-native.cpio"; printf 'conf mail=OUTBOX\n' > "$W/mib/layers/cornerman-dev45.manifest"
G="git -c user.name=t -c user.email=t@t -c init.defaultBranch=main"; ( cd "$W/src" && $G init -q && $G add -A && $G commit -qm x )
fresh() { # HOST RELEASE: a clean node
  for x in root grid etc live unitenabled unitruns unitdown applyfails buildfails badplan fail1 fail7 mib/layers/libffi.cpio mib/layers/libffi.cpio.sha256 mib/layers/cornerman-native.cpio mib/layers/cornerman-native.cpio.sha256; do rm -rf "${W:?}/$x"; done
  mkdir -p "$W/root" "$W/grid" "$W/etc/systemd/system" "$W/etc/grid/commissioning"; : > "$W/calls"
  echo "$1" > "$W/hostname"; [ -z "$2" ] || ln -s "releases/$2" "$W/grid/current"; [ "$1" = ed209m ] && echo x > "$W/mib/layers/cornerman-native.cpio"; [ "$1" = ed209m ] || { : > "$W/live"; sha256sum "$W/usr/bin/rexx" > "$W/root/p9b-rexx-before.txt"; }
  git clone -q --no-checkout "file://$W/src" "$W/root/alchemy"; git -C "$W/root/alchemy" sparse-checkout set $(cd "$W/src"; ls -d packages/p*); git -C "$W/root/alchemy" checkout -q main
  # the commands of the message, word for word but for the folder; the words are joined as ssh joins them
  far git -C "$W/root/alchemy" fetch -q origin
  far git -C "$W/root/alchemy" archive -o "$W/root/orders5.tar" origin/main packages/rexxos_node_orders_v0.1-dev5
  far tar -xf "$W/root/orders5.tar" -C "$W/root"
}
far() { sh -c "$*"; }     # ssh: the words are joined with blanks and a shell reads them again, so quotes are lost
go() { PATH="$W/bin:$PATH" ORDERS_ROOT="$W/root" ORDERS_REPO="$W/root/alchemy" ORDERS_GRID="$W/grid" ORDERS_ETC="$W/etc" ORDERS_SETTLE=0 ORDERS_PROC="$W/proc" ORDERS_OPT="$W/opt" ORDERS_OOREXX="$N/runtime/oorexx" ORDER_STATE="$W/state" far sh "$W/root/packages/rexxos_node_orders_v0.1-dev5/run.sh" "$1" > "$W/out" 2>&1; echo "rc=$?" >> "$W/out"; }

fresh ed209m ed209m-g10-1; go U1; has "U1 runs the real kit here, and says that it had no KVM" "RUN RESULT U1 STOP the µMIs run, but without KVM (accel tcg)"; has "with four checks passed" "UMI-CHECK PASS"; has "and the same units as before" "the same rexxos units are active"; [ ! -e "$W/opt/umi-check" ]; ok "and the kit is gone" $?; hasnot "U1 deploys nothing" "deploy "
grep -q 'IPAddressDeny=any.*MemoryMax=430M' "$W/calls"; ok "with no network and a limit of memory" $?
printf 'INFO processors 2 accel kvm memory\nUMI-CHECK PASS\n' > "$W/u1says"; fresh ed209a ''; go U1; has "U1 with KVM passes on ed209a" "RUN RESULT U1 PASS µMIs run on ed209a with KVM"
printf 'INFO processors 2 accel kvm memory\nUMI-CHECK FAIL 1\n' > "$W/u1says"; go U1; has "a failed check stops" "RUN RESULT U1 STOP UMI-CHECK FAIL 1"; : > "$W/u1says"; go U1; has "no answer stops" "the check gave no result"; rm "$W/u1says"
printf 'MemAvailable:  300000 kB\n' > "$W/proc/meminfo"; go U1; has "too little memory stops" "450 are needed; nothing was changed"; printf 'MemAvailable:  900000 kB\n' > "$W/proc/meminfo"
# U1 as one file, for a node without git (ed209a)
sh "$P/u1/make.sh" "$R/packages/rexxos_node_deploy_v0.1-dev48/rexxos-node-deploy-0.1-dev48.tar.gz" "$W/u1.tar.gz"; gzip -dc "$W/u1.tar.gz" > "$W/u1.tar"; gzip -dc "$P/u1/umi-check.tar.gz" | cmp - "$W/u1.tar"; ok "the U1 file is the one made from the published bundle" $?
u1() { rm -rf "$W/home"; mkdir -p "$W/home" "$W/opt2"; cp "$P/u1/umi-check.tar.gz" "$W/home/"; tar -xzf "$W/home/umi-check.tar.gz" -C "$W/home"; [ -z "$2" ] || echo x >> "$W/home/umi-check/$2"; PATH="$W/bin:$PATH" TMPDIR="$W/tmp" U1_OPT="$W/opt2" U1_PROC="$W/proc" sh "$W/home/umi-check/run.sh" "$1" > "$W/out" 2>&1; }
gone() { [ -z "$(ls -A "$W/home" "$W/opt2" | grep umi)" ]; ok "$1" $?; }
echo real > "$W/u1real"; u1 ed209a; has "the U1 file runs the real kit with its own ooRexx" "UMI-CHECK PASS"; has "and says that it had no KVM" "U1 RESULT ed209a STOP the µMIs run, but without KVM (accel tcg)"; gone "and leaves nothing"
printf 'INFO processors 2 accel kvm memory\nUMI-CHECK PASS\n' > "$W/u1says"; u1 ed209b; has "with KVM it passes" "U1 RESULT ed209b PASS"; rm "$W/u1says"
u1 ed209a kit/bin/umi-starter; has "a changed file: nothing is started" "nothing was started"; gone "and it leaves nothing either"
u1 ed209f; has "the U1 file refuses another name" "the node must be named"
printf 'MemAvailable:  300000 kB\n' > "$W/proc/meminfo"; u1 ed209a; has "too little memory: nothing is started" "450 are needed"; printf 'MemAvailable:  900000 kB\n' > "$W/proc/meminfo"
fresh ed209f ''; go U1; has "U1 refuses london1" "not ed209m, ed209a or ed209b"
fresh ed209m ed209m-g10-1; go G13_A; has "G13_A passes" "RUN RESULT G13_A PASS ORDER PASS"; has "exit code 0" "rc=0"; rel "the release is g13-1" releases/ed209m-g13-1; hasnot "no rollback on a pass" "--rollback"; grep -q '^mi_build build libffi' "$W/calls"; ok "libffi is built when it is not there" $?
: > "$W/calls"; go G13_A; has "a second run only checks" "only the check order"; hasnot "a second run does not deploy" "--apply"; hasnot "a second run builds nothing" "mi_build"
fresh ed209m ed209m-g10-1; : > "$W/buildfails"; go G13_A; has "no libffi: stops at step 2" "STOP ORDER STOP AT 2"; hasnot "and applies nothing" "--apply"
fresh ed209m ed209m-g10-1; : > "$W/badplan"; go G13_A; has "a bad plan stops at step 4" "STOP ORDER STOP AT 4"; hasnot "and is not applied" "--apply"
fresh ed209m ed209m-g10-1; : > "$W/applyfails"; go G13_A; has "a deploy that fails before the switch stops" "release ed209m-g10-1 is still the current one"; hasnot "and is not rolled back to an older one" "--rollback"
fresh ed209m ed209m-g10-1; : > "$W/fail1"; go G13_A; has "a failed check 1 rolls back" "rolled back, the release now is ed209m-g10-1"; has "with exit code 1" "rc=1"
fresh ed209m ed209m-g10-1; : > "$W/fail7"; go G13_A; has "a failed check 7 keeps the release" "release ed209m-g13-1 stays"; hasnot "and does not roll back" "--rollback"
fresh ed209m ed209m-g9-2; go G13_A; has "an unexpected release stops" "nothing was changed"; hasnot "nothing deployed there" "deploy"
fresh ed209f ''; go G13_A; has "G13_A refuses another node" "not ed209m"
OLDREL=ed209f-rto2-smoke-20261022
fresh ed209f $OLDREL; echo "ExecStart=/x $W/etc/grid/commissioning" > "$W/etc/systemd/system/rexxos-mu-queue.service"; go P11_C; has "P11_C passes over the idle smoke release and its own old unit files" "RUN RESULT P11_C PASS ORDER PASS"; grep -qx "grid_release=ed209f-g13-1" "$W/root/rexxos-node-deploy-0.1-dev55/etc/nodes/ed209f.conf"; ok "with the node file of the grid alone" $?; rel "london1 runs g11-1" releases/ed209f-g13-1; hasnot "no unit is stopped on a pass" "systemctl stop"; [ "$(grep -c -- '--apply --only=grid --grid-keys' "$W/calls")" = 1 ]; ok "the grid step is applied once" $?
: > "$W/calls"; go P11_C; has "a second run only checks" "only the check order"; hasnot "a second run makes no keys" "--grid-keys"
fresh ed209f ''; go P11_C; has "P11_C passes on a node with no release too" "RUN RESULT P11_C PASS"
fresh ed209f ed209f-other; go P11_C; has "an unknown release stops it" "nothing was changed"; hasnot "nothing deployed" "deploy"
fresh ed209f $OLDREL; : > "$W/unitruns"; go P11_C; has "a grid unit that runs stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f $OLDREL; printf 'qemu-kvm\0-kernel\0/var/lib/rexxos/k' > "$W/proc/2/cmdline"; go P11_C; printf 'qemu-kvm\0/other/vm' > "$W/proc/2/cmdline"; has "a QEMU of the grid that runs with no unit stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f $OLDREL; : > "$W/unitenabled"; go P11_C; has "a grid unit that is enabled stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f $OLDREL; echo "ExecStart=/x $W/etc/grid/commissioning" > "$W/etc/systemd/system/other.service"; go P11_C; has "another program's unit file that names the old folder stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f $OLDREL; echo k > "$W/etc/grid/commissioning/k"; exec 7< "$W/etc/grid/commissioning/k"; go P11_C; exec 7<&-; has "a program that holds the old folder open stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f $OLDREL; : > "$W/unitdown"; go P11_C; has "a site that is down before stops it" "nothing was changed"; hasnot "nothing applied" "--apply"
fresh ed209f $OLDREL; : > "$W/applyfails"; go P11_C; has "a failed install takes the grid's units down" "own units were stopped"; rel "and the old release is as it was" releases/$OLDREL
fresh ed209f $OLDREL; : > "$W/fail1"; go P11_C; has "a failed check takes the grid's units down" "own units were stopped"; rel "and puts the old release back" releases/$OLDREL
[ "$(grep '^systemctl stop' "$W/calls")" = "systemctl stop rexxos-mi@MN1-ED209F.service rexxos-mu-queue.service rexxos-mu-l2.service" ]; ok "only the grid's own three units are stopped" $?
secrets() { mkdir -p "$W/etc/mail/secrets"; for f in tls.crt tls.key mail-ca.pem users senders dkim.key; do echo k > "$W/etc/mail/secrets/$f"; done; chmod -R go-rwx "$W/etc/mail"; }
fresh ed209f ed209f-g13-1; go P12_R; has "P12_R passes" "RUN RESULT P12_R PASS"; hasnot "P12_R only reads" "deploy"
fresh ed209f ed209f-g13-1; go P12_A; has "no mail release without Tom's files" "lacks: tls.crt tls.key mail-ca.pem users senders dkim.key; nothing was changed"; hasnot "nothing deployed" "deploy"
fresh ed209f ed209f-g13-1; secrets; echo k > "$W/etc/mail/secrets/ca.key"; chmod 600 "$W/etc/mail/secrets/ca.key"; go P12_A; has "the CA key on the server stops it" "Tom must take it away"
fresh ed209f ed209f-g13-1; secrets; chmod 644 "$W/etc/mail/secrets/users"; go P12_A; has "a file that others can read stops it" "others can read something"
fresh ed209f ''; secrets; go P12_A; has "P12_A needs P11.c first" "nothing was changed"; hasnot "nothing deployed" "deploy"
fresh ed209f ed209f-g13-1; secrets; go P12_A; has "P12_A passes" "RUN RESULT P12_A PASS ORDER PASS"; rel "london1 runs the mail release" releases/ed209f-m13-1; [ "$(grep -c '^mi_build build' "$W/calls")" = 2 ]; ok "both layers are built when they are not there" $?
grep -q "service_layer --alchemy $W/root/mail-kit-dev60 needs mail" "$W/calls" && [ -f "$W/root/mail-kit-dev60/packages/p2/f" ] && [ ! -e "$W/root/alchemy/packages/oorexx_imap_v0.1-dev23" ]; ok "the mail packages come out of git beside the checkout, which is as it was" $?
hasnot "no key of the grid is made" "--grid-keys"; hasnot "nothing is forwarded" "forward"
: > "$W/calls"; go P12_A; has "a second run only checks" "only the check order"; hasnot "a second run does not deploy" "--apply"
fresh ed209f ed209f-g13-1; secrets; : > "$W/buildfails"; go P12_A; has "a layer that does not build stops at step 2" "STOP ORDER STOP AT 2"; hasnot "and applies nothing" "--apply"
fresh ed209f ed209f-g13-1; secrets; : > "$W/badplan"; go P12_A; has "a bad plan stops at step 5" "STOP ORDER STOP AT 5"; hasnot "and is not applied" "--apply"
fresh ed209f ed209f-g13-1; secrets; : > "$W/unitdown"; go P12_A; has "a site that is down before stops it" "STOP ORDER STOP AT 1"; hasnot "and nothing is built" "mi_build"
fresh ed209f ed209f-g13-1; secrets; : > "$W/applyfails"; go P12_A; has "a deploy that fails before the switch stops" "release ed209f-g13-1 is still the current one"; hasnot "and is not rolled back" "--rollback"
fresh ed209f ed209f-g13-1; secrets; : > "$W/fail1"; go P12_A; has "a failed check rolls back to the plain MI" "rolled back, the release now is ed209f-g13-1"
fresh ed209m ed209m-g10-1; go P12_A; has "P12_A refuses another node" "not ed209f"; hasnot "nothing deployed there" "deploy"
# X1 (dev6): only reads.  A stand-in root with a key file whose text must never be seen
X=$W/x1; mkdir -p "$X/etc/xtpd" "$X/etc/systemd/system" "$X/opt/rexxos/xtpd-0.1-dev3/pkg/oorexx_xtpd_v0.1-dev3"
sh "$P/x1/look.sh" ed209c > "$W/xo"; [ $? = 1 ] && grep -q '^X1 RESULT ed209c STOP' "$W/xo"; ok "X1 refuses another node" $?
X1_ROOT=$X sh "$P/x1/look.sh" ed209a > "$W/xo"; grep -q '^X1 RESULT ed209a INSTALLED, ' "$W/xo"; ok "X1: the kit is there, not joined" $?
printf 'socket /s\nlisten 3 raw36 198.51.100.7\nlog /xl\n' > "$X/etc/xtpd/xtpd.conf"; echo 'accepted from 198.51.100.8' > "$X/xl"; echo 'ed209m 3 raw36 198.51.100.8' > "$X/etc/xtpd/peers.txt"; echo SECRETNEVERSHOWN > "$X/etc/xtpd/service.keys"
a=$(find "$X" -type f | LC_ALL=C sort | xargs sha256sum); X1_ROOT=$X sh "$P/x1/look.sh" ed209a > "$W/xo"; grep -q '^X1 RESULT ed209a JOINED, ' "$W/xo" && grep -q '^listen 3 raw36 x.x.x.x$' "$W/xo" && grep -q '^accepted from x.x.x.x$' "$W/xo"; ok "X1: joined, with the lines of its files" $?
! grep -q 'NEVERSHOWN\|198\.51' "$W/xo"; ok "X1 shows no key and no address" $?
[ "$a" = "$(find "$X" -type f | LC_ALL=C sort | xargs sha256sum)" ]; ok "X1 changes nothing" $?
! grep -q "^systemd-run.* --pipe " "$W/calls" && ! grep -n "systemd-run" "$P/run.sh" "$P/u1/run.sh" | grep -v "#" | grep -q -- "--pipe"; ok "nothing hands the service manager a descriptor" $?
[ $bad = 0 ] && echo "RESULT PASS" || { echo "RESULT FAIL"; exit 1; }
