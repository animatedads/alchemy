# kit.sh : the tools of the Rexxmas C++ lane. Use:   REPO=/path/to/alchemy . handover/kit.sh
# REPO is a checkout of the alchemy repository. PKG is the package folder this file lies in (worked out here).
# Architecture: Tom Dyer. This kit: Claude (Fable 5.2), 31 December 2026.
PKG="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
: "${REPO:?set REPO to the alchemy checkout first}"
export REPO; KIT_REPO="$REPO"; P="$REPO/packages"
export ESTATE="$P/oorexx_crypto_v0.8.7/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.7/native:${LD_LIBRARY_PATH:-}"
export CRYPTO_REXX_DIR="$P/oorexx_crypto_v0.8.7/src"
export REXX_PATH="$PKG/src:$ESTATE"
# kitcheck : name every tool and say if it is there. Run it first.
kitcheck(){ for t in rexx g++ python3 git sha256sum; do if command -v $t >/dev/null; then echo "ok   $t"; else echo "MISSING $t"; fi; done
 for d in "$PKG/src/CppInterpreter.cls" "$PKG/cpp.rex" "$KIT_REPO/tools/alchemy_submit.py" "$P/oorexx_crypto_v0.8.7/src" "$P/oorexx_foreign_runtime_v0.22.6/rexx" "$P/oorexx_rexxmas_connector_v0.1" "$P/oorexx_rexxmas_connector_openssl_v0.1" "$P/oorexx_rexxmas_c_interpreter_v0.8/shared"; do if [ -e "$d" ]; then echo "ok   $d"; else echo "MISSING $d"; fi; done
 echo 'std::cout << 6 * 7 << "\n";' > /tmp/kit_one.txt; gb /tmp/kit_one.txt; }
# g STATEMENTS BEFORE_MAIN : one case under g++ 13 with sanitizers and under the interpreter
g(){ printf "#include <bits/stdc++.h>\n#include <coroutine>\n%s\nint main(){ %s return 0; }\n" "$2" "$1" > $T/g.cpp
 if ! g++ -std=c++20 -fsanitize=address,undefined -fno-sanitize-recover=all -w -o $T/g $T/g.cpp 2>$T/err; then echo "NOCOMPILE ${1:0:150}: $(grep -m1 error $T/err | cut -c1-150)"; return; fi
 want=$(cd $T; timeout 10 ./g 2>/dev/null; echo "[$?]"); got=$(cd $T; timeout -s KILL 20 rexx "$PKG/cpp.rex" $T/g.cpp 2>&1; echo "[$?]")
 if [ "$(echo "$want"|tr -d '\n')" = "$(echo "$got"|tr -d '\n')" ]; then echo "ok"; else k=WRONG; case "$got" in *error:*|*refused*|*supported*|*Error*|*'[124]'*) k=REFUSED;; esac; echo "$k ${1:0:230} ||| ${2:0:200}"; echo "   g++: $want" | head -2 | cut -c1-200; echo "   rexxmas: $got" | head -2 | cut -c1-220; fi; }
# gb FILE : every line "statements ||| text before main" of a probe file. Prints WRONG, REFUSED, NOCOMPILE lines and the count of ok.
gb(){ T=$(mktemp -d); n=0; while IFS= read -r l; do [ -z "$l" ] && continue; case "$l" in '#'*) continue;; *'|||'*) r=$(g "${l%%|||*}" "${l#*|||}");; *) r=$(g "$l" "");; esac; if [ "$r" = ok ]; then n=$((n+1)); else echo "$r"; fi; done < "$1"; echo "$1: $n ok"; rm -rf $T; }
# gball : every probe file of the package. All lines must be ok.
gball(){ for f in "$PKG"/tests/manual/library/*.txt; do case "$f" in *OPEN_library.txt) continue;; esac; gb "$f" | tail -1; done; }
# kept : the eight folders of kept whole programs. Each line must say "agree" with the full count: 18 21 16 10 12 10 10 21.
kept(){ for d in bench33 fresh33 blind33 blind33b blind33c blind33d blind33e ub33; do a=0; for f in "$PKG"/handover/kept/$d/*.cpp; do n=$(basename $f .cpp); r=$( (ulimit -v 1500000; timeout 60 rexx "$PKG/handover/run_kept.rex" "$PKG/handover/kept/$d" "/$n.cpp" 2>&1) ); case "$r" in *TOTAL*AGREE*|*TOTAL*NAMED*) a=$((a+1));; *TOTAL*) echo "$r" | grep -v TOTAL | cut -c1-300;; *) echo "HANG $d $n";; esac; done; echo "$d: $a agree"; done; }
# small FOLDER FILE.. : each line of the probe files becomes a small case (NAME.cpp and NAME.exp with the answer of g++)
small(){ (cd /tmp && python3 "$PKG/handover/lines2small.py" "$@"); }
# dups : a method name twice in one class makes the whole file fail to load. Must print nothing.
dups(){ awk '/^::class/{c=$2} /^::method/{k=c" "$2; if(seen[k]++)print "DUP "k}' "$PKG/src/CppInterpreter.cls"; }
# full : the package's own test run, all of it. Must end with exit 0.
full(){ ( export REXX_PATH="$PKG/src:$P/oorexx_rexxmas_connector_v0.1:$P/oorexx_rexxmas_connector_v0.1/src:$P/oorexx_rexxmas_connector_openssl_v0.1:$P/oorexx_rexxmas_connector_openssl_v0.1/src:$ESTATE"; cd "$PKG"; CPP_FULL=1 C_CORPUS="$P/oorexx_rexxmas_c_interpreter_v0.8/shared" sh run_tests.sh > /tmp/full.txt 2>&1; echo "exit $?"; grep -i 'asserts\|ok, \|of \|fail' /tmp/full.txt | cut -c1-70 ); }
# manifest : write MANIFEST.sha256 anew. Do it last, after every edit.
manifest(){ ( cd "$PKG"; find . -type f ! -name MANIFEST.sha256 | LC_ALL=C sort | xargs -d '\n' sha256sum > MANIFEST.sha256; sha256sum -c MANIFEST.sha256 2>&1 | grep -vc ': OK$' ); }
