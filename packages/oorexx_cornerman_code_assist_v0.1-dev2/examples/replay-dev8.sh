#!/bin/sh
set -eu
# Trusted local Git clone + fresh private output directory. No repository writes.
if [ "$#" -ne 2 ]; then echo "usage: $0 VERIFIED_LOCAL_REPO PRIVATE_OUTPUT_DIR" >&2; exit 2; fi
repo=$(cd "$1" && pwd)
mkdir -p "$2"
out=$(cd "$2" && pwd)
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
commit=7f8bd74ccacd0e5f13dabb500484ace5e3315743
test "$(git -C "$repo" rev-parse "$commit^{commit}")" = "$commit"
for spec in 'Cornerman:oorexx_cornerman_v0.1-dev8:8:89d38fe244a89e7bcc608841ede15389a3bd4ab9' 'Dispatch:alchemy_secured_dispatch_v0.1-dev6:6:34cb0ef20dd146814e9466e3d2196f8a8f5dc764' 'Roles:oorexx_access_roles_v0.1-dev3:3:534ff0f3eb697f4266038f96a2347695a249c11a'; do
  IFS=: read -r component package level tree <<EOT
$spec
EOT
  test "$(git -C "$repo" rev-parse "$commit:packages/$package")" = "$tree"
  mkdir "$out/$component"
  git -C "$repo" archive "$commit:packages/$package" | tar -x -C "$out/$component"
  "$root/bin/code-assist" scan "$out/$component" "$component" "$package" "$level" "git-tree:$tree" "$out/$component.psv"
done
printf '%s\n' "$out/Cornerman.psv" "$out/Dispatch.psv" "$out/Roles.psv" > "$out/manifest.txt"
"$root/bin/code-assist" query "$out/manifest.txt" stats > "$out/stats.txt"
"$root/bin/code-assist" query "$out/manifest.txt" impact Dispatch.SessionDispatcher.dispatch 25 1 > "$out/dispatch-direct.txt"
"$root/bin/code-assist" query "$out/manifest.txt" impact Dispatch.SessionDispatcher.dispatch 25 2 > "$out/dispatch-transitive.txt"
"$root/bin/code-assist" query "$out/manifest.txt" impact Dispatch.SecuredIngress.invoke 25 1 > "$out/invoke-direct.txt"
"$root/bin/code-assist" query "$out/manifest.txt" impact Dispatch.SecuredIngress.invoke 25 2 > "$out/invoke-transitive.txt"
