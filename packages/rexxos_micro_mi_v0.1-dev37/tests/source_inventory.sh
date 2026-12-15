#!/bin/sh
# Read-only inventory for the exact upstream ooRexx source revision.
set -eu
[ "$#" -eq 1 ] || { echo 'usage: source_inventory.sh /path/to/oorexx-trunk' >&2; exit 2; }
root=$(cd "$1" && pwd)
expected=95125325c354ca3531956dd6ee9d11bb60217795
expected_tree=83238e89c7d4966c9c27345e12ddcba829605bf9
if [ -e "$root/.git" ] && git -C "$root" rev-parse --verify HEAD >/dev/null 2>&1; then
    rev=$(git -C "$root" rev-parse HEAD)
    tree=$(git -C "$root" rev-parse 'HEAD^{tree}')
    [ "$rev" = "$expected" ] && [ "$tree" = "$expected_tree" ] || { echo 'BLOCKED: unexpected git revision/tree' >&2; exit 77; }
    [ -z "$(git -C "$root" status --porcelain --untracked-files=all)" ] || { echo 'BLOCKED: modified source checkout' >&2; exit 77; }
    git -C "$root" log -1 --format=%B | grep -Fq 'git-svn-id: https://svn.code.sf.net/p/oorexx/code-0/main/trunk@13938 ' || { echo 'BLOCKED: SVN provenance absent' >&2; exit 77; }
    printf 'SOURCE GIT %s\nSOURCE TREE %s\n' "$rev" "$tree"
elif [ -d "$root/.svn" ]; then
    command -v svn >/dev/null || { echo 'BLOCKED: svn required for revision verification' >&2; exit 77; }
    rev=$(svn info --show-item revision "$root")
    url=$(svn info --show-item url "$root")
    [ "$rev" = 13938 ] || { echo "BLOCKED: expected r13938, found r$rev" >&2; exit 77; }
    [ "$url" = https://svn.code.sf.net/p/oorexx/code-0/main/trunk ] || { echo 'BLOCKED: unexpected upstream URL' >&2; exit 77; }
    [ "$(svnversion "$root")" = 13938 ] && [ -z "$(svn status "$root")" ] || { echo 'BLOCKED: mixed or modified working copy' >&2; exit 77; }
    printf 'SOURCE URL %s\n' "$url"
else
    # GitHub source tarballs contain the tree, not the commit object.
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT HUP INT TERM
    git init -q --bare "$tmp/repo"
    (cd "$root" && git --git-dir="$tmp/repo" --work-tree="$root" -c core.autocrlf=false -c core.filemode=true add -f --all -- .)
    tree=$(git --git-dir="$tmp/repo" write-tree)
    [ "$tree" = "$expected_tree" ] || { echo "BLOCKED: archive tree $tree differs from pinned tree" >&2; exit 77; }
    printf 'SOURCE ARCHIVE TREE %s (commit mapping verified separately)\n' "$tree"
fi
[ -f "$root/CMakeLists.txt" ] && [ -d "$root/interpreter" ] && [ -d "$root/rexxapi" ] && [ -d "$root/common/platform" ] || { echo 'BLOCKED: source tree incomplete' >&2; exit 77; }
printf 'SOURCE REVISION 13938\n'
cd "$root"
find common/platform interpreter/platform rexxapi -type f \( -name '*.cpp' -o -name '*.hpp' -o -name '*.h' \) | LC_ALL=C sort
