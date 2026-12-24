#!/usr/bin/env python3
"""Compile a portable native RexxUtil registration table, leaving upstream untouched."""
import argparse, hashlib, json, pathlib, re, shlex, subprocess
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('source',type=pathlib.Path); p.add_argument('compile_commands',type=pathlib.Path);p.add_argument('out',type=pathlib.Path)
a=p.parse_args(); source=a.source.resolve(strict=True); out=a.out.resolve(); out.mkdir(parents=True,exist_ok=False)
root=pathlib.Path(__file__).resolve().parent.parent
subprocess.run(['sh',str(root/'tests/source_inventory.sh'),str(source)],check=True,stdout=subprocess.DEVNULL)
relative='interpreter/runtime/RexxUtilCommon.cpp'; header='interpreter/platform/unix/SysRexxUtilFunctions.h'
# Keep runtime semaphores and useful diagnostics. The common routines stay untouched.
omit={'SysSetPriority','SysFork','SysWait','SysCreatePipe','SysCls','SysGetKey','SysMkDir','SysSetFileDateTime','SysGetFileDateTime','SysQueryProcess'}
raw=(source/header).read_text(); seen=set(); lines=[]
# Common routines are in RexxUtilCommon.cpp. The additional portable set is
# the intersection of the two platform registration names, less the explicitly
# excluded functions. No platform implementation is linked by this profile.
pattern=r'INTERNAL_ROUTINE\(\s*(\w+)\s*,\s*(\w+)\s*\)'
win={name for name,entry in re.findall(pattern,(source/'interpreter/platform/windows/SysRexxUtilFunctions.h').read_text())}
unix=dict(re.findall(pattern,raw))
omit |= set(unix)-win
expected_removed={unix[name] for name in omit}-{entry for name,entry in unix.items() if name not in omit}
(out/'retained-platform-names.txt').write_text('\n'.join(sorted(set(unix)-omit))+'\n')
for line in raw.splitlines(keepends=True):
    m=re.fullmatch(r'\s*INTERNAL_ROUTINE\(\s*(\w+)\s*,\s*(\w+)\s*\)\s*',line)
    if m and m[1] in omit:
        if m[1] in seen: raise SystemExit('Unexpected registration '+line)
        seen.add(m[1]); continue
    lines.append(line)
if seen!=omit: raise SystemExit('Unexpected upstream registration table')
(out/'SysRexxUtilFunctions.h').write_text(''.join(lines)); (out/'excluded.txt').write_text('\n'.join(sorted(seen))+'\n')
rows=json.loads(a.compile_commands.read_text()); matches=[]
for row in rows:
    args=row.get('arguments') or shlex.split(row['command']); cwd=pathlib.Path(row['directory']); original=(cwd/row['file']).resolve()
    if original.as_posix().endswith('/'+relative) and '-Drexx_EXPORTS' in args: matches.append((cwd,original,args))
if len(matches)!=1: raise SystemExit('Expected one RexxUtilCommon compile command')
cwd,original,args=matches[0]; configured=original.parents[2]
for rel in (relative,header):
    if (configured/rel).read_bytes()!=(source/rel).read_bytes(): raise SystemExit('Configured source differs from verified source: '+rel)
# Match dev18 code generation; the overlay overrides just the platform registration header.
base=[args[0],'-I'+str(root/'port'),'-I'+str(root/'src')]; skip=False
for arg in args[1:]:
    if skip: skip=False; continue
    if arg in ('-o','-MF','-MT','-MQ','-MJ'): skip=True; continue
    if arg in ('-c','-MD','-MMD','-MP','-MG') or arg.startswith(('-MF','-MT','-MQ','-MJ')): continue
    if not arg.startswith('-') and (cwd/arg).resolve()==original: continue
    base.append(arg)
base+=['-fno-builtin','-fno-stack-protector','-fno-pic','-fno-pie','-mno-red-zone','-msse2','-mno-avx','-ffunction-sections','-fdata-sections','-fno-lto']
for mode,overlay in [('control',[]),('candidate',['-I'+str(out)])]:
    obj=out/(mode+'.o');cmd=base[:1]+overlay+base[1:]+['-c','-o',str(obj),str(original)]
    subprocess.run(cmd,cwd=cwd,check=True)
    data=subprocess.check_output(['nm','-u',str(obj)],text=True);(out/(mode+'.undefined.txt')).write_text(data)
    print(mode,'compiled',hashlib.sha256(obj.read_bytes()).hexdigest())
    if mode=='control': before={l.split()[-1] for l in data.splitlines() if l.split()[0]=='U'}
    else: after={l.split()[-1] for l in data.splitlines() if l.split()[0]=='U'}
if before-after!=expected_removed or after-before: raise SystemExit('Unexpected reference delta: '+str((before-after,after-before)))
print('PASS removed exactly',len(expected_removed),'excluded routine references;',len(omit),'excluded registrations; no new references')
