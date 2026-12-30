#!/usr/bin/env python3
"""Generate compile commands for verified r13938 without the optional ncurses target.
The original source tree stays unchanged. This is a diagnostic configuration,
not a normal distribution build. No source execution or installation.
"""
import argparse,json,pathlib,shutil,subprocess
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('source',type=pathlib.Path);p.add_argument('scratch',type=pathlib.Path);a=p.parse_args()
root=pathlib.Path(__file__).resolve().parent.parent
source=a.source.resolve(strict=True);scratch=a.scratch.resolve()
subprocess.run(['sh',str(root/'tests/source_inventory.sh'),str(source)],check=True,stdout=subprocess.DEVNULL)
scratch.mkdir(parents=True,exist_ok=False)
copy=scratch/'config-source';config=scratch/'config'
shutil.copytree(source,copy,symlinks=True,ignore=shutil.ignore_patterns('.git','.svn'))
cmake=copy/'CMakeLists.txt';t=cmake.read_text()
needle='if (NOT WIN32 AND NOT ORX_WASM)\n   # need to copy this to the binary dir\n   copy_build_file(ncurses.cls'
if t.count(needle)!=1:raise SystemExit('Unexpected CMake layout; no automatic edit')
cmake.write_text(t.replace(needle,'if (FALSE) # optional curses extension not needed for native census\n   # need to copy this to the binary dir\n   copy_build_file(ncurses.cls'))
subprocess.run(['cmake','-S',str(copy),'-B',str(config),'-DORX_ENABLE_IPO=OFF','-DCMAKE_EXPORT_COMPILE_COMMANDS=ON'],check=True)
rows=json.loads((config/'compile_commands.json').read_text())
# Redirect source inputs/includes to the pinned original tree; retain generated
# headers and working directories in the out-of-tree CMake configuration.
for row in rows:
    for k in ('directory','file','command','output'):
        if k in row:row[k]=row[k].replace(str(copy),str(source))
    if 'arguments' in row:row['arguments']=[s.replace(str(copy),str(source)) for s in row['arguments']]
output=config/'compile_commands.verified.json';output.write_text(json.dumps(rows,indent=2)+'\n');print(output)
