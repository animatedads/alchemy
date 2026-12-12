#!/bin/sh
# Disposable fixture, not a Jammy release image or a boot test.
set -eu
here=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
helper=$here/bin/mi-image
work=$(mktemp -d); trap 'rm -rf -- "$work"' EXIT; trap 'exit 1' HUP INT TERM
root=$work/root; mkdir -p "$root/etc/rexxos-mi" "$root/opt/rexxos-mi/bin" "$root/usr/bin"
printf 'contract fixture\n' > "$root/etc/rexxos-mi/contract-v1"
printf '#!/bin/sh\nexit 0\n' > "$root/opt/rexxos-mi/bin/runner"; chmod 755 "$root/opt/rexxos-mi/bin/runner"
printf 'runtime fixture\n' > "$root/usr/bin/runtime"
ln -s usr/bin "$root/bin"
sha=$(sha256sum < "$root/opt/rexxos-mi/bin/runner" | cut -d' ' -f1)
pass() { printf 'PASS %s\n' "$*"; }
reject() { label=$1; shift; if "$@" > /dev/null 2>&1; then echo "FAIL $label"; exit 1; fi; pass "$label"; }
a=$work/image.tar; b=$work/second.tar
hash=$($helper seal "$root" "$a" "$sha"); [ "$(sha256sum < "$a" | cut -d' ' -f1)" = "$hash" ]; pass 'full archive digest'
touch "$root/usr/bin/runtime"
[ "$($helper seal "$root" "$b" "$sha")" = "$hash" ]; cmp "$a" "$b"; pass 'canonical deterministic image'
$helper verify-root "$root" "$hash"; pass 'prepared root verified'
reject 'no overwrite' "$helper" seal "$root" "$a" "$sha"
reject 'wrong runner digest' "$helper" seal "$root" "$work/wrong.tar" "$(printf '%064d' 0)"
reject 'archive cannot be inside root' "$helper" seal "$root" "$root/inside.tar" "$sha"
printf 'tampered\n' >> "$root/usr/bin/runtime"
reject 'runtime file tampering' "$helper" verify-root "$root" "$hash"
printf 'runtime fixture\n' > "$root/usr/bin/runtime"
chmod 755 "$root/usr/bin/runtime"
reject 'runtime mode tampering' "$helper" verify-root "$root" "$hash"
chmod 644 "$root/usr/bin/runtime"
ln -s /tmp "$root/extra"
reject 'symlink addition alters digest' "$helper" verify-root "$root" "$hash"
rm "$root/extra"
chmod u+s "$root/usr/bin/runtime"
reject 'set-ID content refused' "$helper" seal "$root" "$work/suid.tar" "$sha"
chmod u-s "$root/usr/bin/runtime"
mkfifo "$root/fifo"
reject 'special file refused' "$helper" seal "$root" "$work/fifo.tar" "$sha"
rm "$root/fifo"
mv "$root/opt" "$root/opt-real"; ln -s opt-real "$root/opt"
reject 'linked critical ancestor refused' "$helper" seal "$root" "$work/link.tar" "$sha"
rm "$root/opt"; mv "$root/opt-real" "$root/opt"
# Exercise the production instantiate command under a dedicated non-root fixture account.
mkdir "$work/instances"; chmod 700 "$work/instances"
if [ "$(id -u)" = 0 ]; then
 chmod 755 "$work"; chmod 644 "$a"; chown nobody "$work/instances"
 as_user() { runuser -u nobody -- "$@"; }
else
 as_user() { "$@"; }
fi
as_user "$helper" instantiate "$a" "$hash" "$work/instances/one"
as_user "$helper" verify-root "$work/instances/one" "$hash"; pass 'unprivileged instance one verified'
as_user "$helper" instantiate "$a" "$hash" "$work/instances/two"
as_user "$helper" verify-root "$work/instances/two" "$hash"; pass 'unprivileged instance two verified'
as_user sh -c 'printf x >> "$1/usr/bin/runtime"' sh "$work/instances/one"
reject 'first instance modified' as_user "$helper" verify-root "$work/instances/one" "$hash"
as_user "$helper" verify-root "$work/instances/two" "$hash"; pass 'second instance independent'
reject 'existing incarnation root refused' as_user "$helper" instantiate "$a" "$hash" "$work/instances/two"
reject 'incorrect archive hash refused' as_user "$helper" instantiate "$a" "$(printf '%064d' 0)" "$work/instances/three"
[ ! -e "$work/instances/three" ]; pass 'failed extraction not published'
[ -z "$(find "$work/instances" -maxdepth 1 -name '.mi-stage.*' -printf x -quit)" ]; pass 'temporary extraction removed'
echo 'IMAGE SUITE PASSED'
