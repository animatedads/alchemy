#!/bin/sh
# Hosted-only qualification of the real image loader. No modifications to the
# verified upstream source, no deployment, no native execution claim.
set -eu
[ "$#" -eq 2 ] || { echo 'usage: hosted_image_witness.sh VERIFIED_SOURCE NEW_SCRATCH' >&2; exit 2; }
root=$(cd "$(dirname "$0")/.." && pwd)
source=$(cd "$1" && pwd)
sh "$root/tests/source_inventory.sh" "$source" >/dev/null
mkdir "$2"
scratch=$(cd "$2" && pwd)
python3 - "$source" "$scratch/source" <<'PY'
import pathlib, shutil,sys
src,dst=map(pathlib.Path,sys.argv[1:])
shutil.copytree(src,dst,symlinks=True,ignore=shutil.ignore_patterns('.git','.svn'))
p=dst/'CMakeLists.txt';t=p.read_text();a='if (NOT WIN32 AND NOT ORX_WASM)\n   # need to copy this to the binary dir\n   copy_build_file(ncurses.cls';assert t.count(a)==1
p.write_text(t.replace(a,'if (FALSE) # optional curses extension not needed for image witness\n   # need to copy this to the binary dir\n   copy_build_file(ncurses.cls'))
PY
cmake -S "$scratch/source" -B "$scratch/build" -DORX_ENABLE_IPO=OFF -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
cmake --build "$scratch/build" --target rexx_img -j "${JOBS:-4}"
cp "$scratch/build/lib/rexx.img" "$scratch/rexx-r13938.img"
mv "$scratch/build/lib/rexx.img" "$scratch/build/lib/rexx.img.original"
sha256sum "$scratch/rexx-r13938.img"
# Retain actual restoration logic; replace only the loader boundary.
python3 "$root/tests/prepare_saved_image_bridge.py" "$scratch/source/interpreter/memory/RexxMemory.cpp" "$scratch/source/interpreter/memory/RexxMemory.native.cpp"
mv "$scratch/source/interpreter/memory/RexxMemory.native.cpp" "$scratch/source/interpreter/memory/RexxMemory.cpp"
cp "$root/port/SavedImage.hpp" "$root/port/SavedImage.cpp" "$scratch/source/interpreter/memory/"
python3 - "$scratch/source/CMakeLists.txt" <<'PY'
import pathlib,sys
p=pathlib.Path(sys.argv[1]);t=p.read_text();a='${build_memory_dir}/RexxMemory.cpp)';assert t.count(a)==1
p.write_text(t.replace(a,'${build_memory_dir}/RexxMemory.cpp\n            ${build_memory_dir}/SavedImage.cpp)'))
PY
cmake --build "$scratch/build" --target rexx -j "${JOBS:-4}"
"${CXX:-g++}" -std=c++17 -Wall -Wextra -Werror -I"$scratch/source/api" -I"$scratch/source/api/platform/unix" -I"$root/port" "$root/tests/hosted_image_witness.cpp" -L"$scratch/build/lib" -Wl,-rpath,"$scratch/build/lib" -lrexx -lrexxapi -o "$scratch/hosted-image-witness"
(cd "$scratch"; PATH="$scratch/build/bin:$PATH" LD_LIBRARY_PATH="$scratch/build/lib" timeout 20 "$scratch/hosted-image-witness" "$scratch/rexx-r13938.img")
