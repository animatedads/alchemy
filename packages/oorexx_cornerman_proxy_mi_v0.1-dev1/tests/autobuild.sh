#!/bin/sh
# the service definition against the published deployer: the layer is built, carries no secret, and the check that the MI runs
# first passes from the layer's own files with the bundle's ooRexx (that of the MI). No root. Code: Claude (Opus 5.6).
set -eu; umask 077; here=$(cd "$(dirname "$0")/.." && pwd); : "${ALCHEMY_REPO_ROOT:?}"; W=$(mktemp -d); readonly W; trap 'rm -rf "$W"' EXIT
command -v cpio >/dev/null || { echo "FAIL there is no cpio here"; exit 1; }
D=$ALCHEMY_REPO_ROOT/packages/rexxos_node_deploy_v0.1-dev60; (cd "$D" && sha256sum -c --quiet ./*.sha256); mkdir "$W/b" "$W/n" "$W/r" "$W/s" "$W/alc" "$W/alc/packages"
tar -xzf "$D"/rexxos-node-deploy-*.tar.gz -C "$W/b" --strip-components=1; tar -xzf "$W/b/newshell/newshell-kit.tar.gz" -C "$W/n"
for p in "$ALCHEMY_REPO_ROOT"/packages/*; do ln -s "$p" "$W/alc/packages/"; done; rm -f "$W/alc/packages/oorexx_cornerman_proxy_mi_v0.1-dev1"; ln -s "$here" "$W/alc/packages/oorexx_cornerman_proxy_mi_v0.1-dev1"
NODEDEPLOY_NEWSHELL="$W/n/opt/newshell" NODEDEPLOY_STATE="$W/nd" sh "$W/b/service_layer.sh" --alchemy "$W/alc" --work "$W/w" --net 3 --resolver 9.9.9.9 --node newyork1 --zone US build "$here/services/proxy.service" > "$W/out" 2>&1 || { tail -8 "$W/out"; echo "FAIL the layer"; exit 1; }
(cd "$W/r" && cpio -id --quiet < "$W/w/layers/proxy-dev2.cpio"); S=$W/r/etc/grid/service; P=$W/r/srv/alchemy/packages
grep -q '^address 02:52:53:00:00:03 10.209.3.2 ' "$S"; grep -q '^name=newyork1-web$' "$W/r/etc/proxy/proxy.rules"; grep -q '^xtp-wire 10.209.3.2 eth1$' "$W/r/etc/proxy/proxy.rules"
[ -z "$(find "$W/r" -name '*.keys' -o -name 'owner.rules' -o -path '*/secrets/*')" ] || { echo "FAIL a secret in the layer"; exit 1; }
printf 'web.proxy\t00000000000000a1\tencrypt\tchacha20poly1305\t%064d\n' 7 > "$W/s/xtp.keys"; printf 'user tom %064d\n' 1 > "$W/s/owner.rules"
sed "s#/srv/alchemy/packages#$P#;s#/etc/proxy/secrets#$W/s#;s#^name=.*#name=check-$$#" "$W/r/etc/proxy/proxy.rules" > "$W/rules"
RP=$(sed -n 's/^setenv REXX_PATH //p' "$S" | sed "s#/srv/alchemy#$W/r/srv/alchemy#g;s#/usr/local/bin#$W/r/usr/local/bin:$W/b/runtime/oorexx/bin#")
mkdir "$W/k"; tar -xzf "$W/b/xtpd/xtpd-field-kit.tar.gz" -C "$W/k" --strip-components=1
c() { ( cd "$P/oorexx_browser_v0.1-dev33/deps/api-client/src"; env -i PATH=/usr/bin:/bin HOME="$W" REXX_PATH="$RP" LD_LIBRARY_PATH="$W/b/runtime/oorexx/lib:$W/k/native:$P/oorexx_browser_v0.1-dev33/deps/foreign" REXXMAS_FOREIGN_DIR="$P/oorexx_browser_v0.1-dev33/deps/foreign" "$W/b/runtime/oorexx/bin/rexx" "$P/oorexx_cornerman_proxy_v0.1-dev2/bin/check.rex" "$1" ) || true; }
c "$W/rules" > "$W/check" 2>&1; tail -1 "$W/check" | grep -q '^PROXY CHECK PASS$' || { cat "$W/check"; echo "FAIL the check"; exit 1; }
: > "$W/s/owner.rules"; c "$W/rules" > "$W/check2" 2>&1; tail -1 "$W/check2" | grep -q 'FAIL$' || { echo "FAIL a proxy without users passed its check"; exit 1; }
echo "PASS the layer ($(stat -c %s "$W/w/layers/proxy-dev2.cpio") bytes), its check, and the check without the owner's file"
