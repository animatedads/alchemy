#!/usr/bin/env python3
"""Read-only syntax/object qualification of actual r13938 C++ call sites.
Requires a normal out-of-tree upstream CMake compile_commands.json.
Never builds or runs a fake interpreter, and does not change upstream source.
"""
import argparse, json, pathlib, shlex, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
root = pathlib.Path(__file__).resolve().parent.parent
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('source_dir',type=pathlib.Path)
parser.add_argument('compile_commands',type=pathlib.Path)
parser.add_argument('--objects',type=pathlib.Path,help='optional new directory for real hosted object files and undefined symbol reports')
parser.add_argument('--all-shared',action='store_true',help='include the complete shared interpreter C++ target, excluding unported platform files')
parser.add_argument('--native-candidate',action='store_true',help='use freestanding x86-64 code generation and trusted memory image bridge; still uses upstream Linux configuration headers')
parser.add_argument('--hosted-headers',action='store_true',help='native codegen but enable GCC hosted STL declarations; does not imply a hosted link')
parser.add_argument('--jobs',type=int,default=1,help='bounded parallel compiler processes (1..16)')
opt=parser.parse_args()
if not 1 <= opt.jobs <= 16: parser.error('--jobs must be 1..16')
if opt.hosted_headers and not opt.native_candidate:
    parser.error('--hosted-headers requires --native-candidate')
if opt.native_candidate and not (opt.objects and opt.all_shared):
    parser.error('--native-candidate requires --objects and --all-shared')
if opt.all_shared and not opt.objects:
    parser.error('--all-shared requires --objects')
source=opt.source_dir.resolve(strict=True)
if opt.objects:
    opt.objects=opt.objects.resolve()
    opt.objects.mkdir(parents=True,exist_ok=False)
subprocess.run(['sh', str(root/'tests/source_inventory.sh'), str(source)], check=True, stdout=subprocess.DEVNULL)
commands = json.loads(opt.compile_commands.read_text())

def check(relative, replacement=None):
    original = source / relative
    matches = []
    for row in commands:
        cwd = pathlib.Path(row['directory'])
        if (cwd / row['file']).resolve() == original:
            matches.append(row)
    if not matches:
        raise RuntimeError('no compile command for '+relative)
    row = next((row for row in matches if '-Drexx_EXPORTS' in (row.get('arguments') or shlex.split(row['command']))),matches[0])
    cwd = pathlib.Path(row['directory'])
    args = row.get('arguments') or shlex.split(row['command'])
    # CMake's native compiler invocation, not a shell. Preserve its generated
    # include directories, macros, ABI and language flags, remove output/deps.
    result = [args[0], '-I'+str(root/'port'), '-I'+str(root/'src')]
    skip = False
    for arg in args[1:]:
        if skip:
            skip = False
            continue
        if arg in ('-o', '-MF', '-MT', '-MQ', '-MJ'):
            skip = True
            continue
        if arg in ('-c', '-MD', '-MMD', '-MP', '-MG'):
            continue
        if arg.startswith(('-MF','-MT','-MQ','-MJ')):
            continue
        if not arg.startswith('-') and (cwd/arg).resolve() == original:
            continue
        result.append(arg)
    if opt.native_candidate:
        if not opt.hosted_headers:
            result.append('-ffreestanding')
        result.extend(['-fno-builtin','-fno-stack-protector','-fno-pic','-fno-pie','-mno-red-zone','-msse2','-mno-avx','-ffunction-sections','-fdata-sections'])
    if opt.objects:
        target=opt.objects/(relative.replace('/','_')+'.o')
        result.extend(['-fno-lto','-c','-o',str(target)])
    else:
        result.append('-fsyntax-only')
    result.append(str(replacement or original))
    print('CHECK',relative,'=>',replacement or original, flush=True)
    rc=subprocess.run(result, cwd=cwd).returncode
    if rc:
        print('FAIL',relative,'rc',rc,flush=True)
        return False
    if opt.objects:
        with target.with_suffix('.undefined.txt').open('w') as f:
            subprocess.run(['nm','-uC',str(target)],stdout=f,check=True)
    print('PASS',relative, flush=True)
    return True

cases=[
    ('interpreter/platform/unix/SysActivity.cpp',root/'port/SysActivityRexx.cpp'),
    ('interpreter/concurrency/Activity.cpp',None),
    ('interpreter/concurrency/ActivityManager.cpp',None),
    ('interpreter/platform/unix/MemorySupport.cpp',root/'port/MemorySupportRexx.cpp'),
]
if opt.native_candidate:
    patched=opt.objects/'RexxMemory.native.cpp'
    subprocess.run([sys.executable,str(root/'tests/prepare_saved_image_bridge.py'),str(source/'interpreter/memory/RexxMemory.cpp'),str(patched)],check=True)
    cases.append(('interpreter/memory/RexxMemory.cpp',patched))
if opt.all_shared:
    known={relative for relative,_ in cases}
    extra=set()
    for row in commands:
        args=row.get('arguments') or shlex.split(row['command'])
        if '-Drexx_EXPORTS' not in args:
            continue
        path=(pathlib.Path(row['directory'])/row['file']).resolve()
        try:
            relative=path.relative_to(source)
        except ValueError:
            continue
        if relative.suffix!='.cpp' or not relative.parts or relative.parts[0] not in ('interpreter','common'):
            continue
        # Exclude platform-specific TUs. The common interpreter platform
        # directory is shared and included; four replacements stay explicit.
        if 'platform' in relative.parts:
            i=relative.parts.index('platform')
            if len(relative.parts)<=i+1 or relative.parts[i+1]!='common':
                continue
        if relative.as_posix() not in known:
            extra.add(relative.as_posix())
    if not extra:
        raise RuntimeError('no shared target entries; check CMake target selection')
    cases.extend((name,None) for name in sorted(extra))
    (opt.objects/'selected-units.txt').write_text('\n'.join(name for name,_ in cases)+'\n')
with ThreadPoolExecutor(max_workers=opt.jobs) as pool:
    results=list(pool.map(lambda case: check(*case),cases))
if opt.objects:
    (opt.objects/'results.tsv').write_text('\n'.join(('PASS' if ok else 'FAIL')+'\t'+name for (name,_),ok in zip(cases,results))+'\n')
    # Union strong undefined and external definitions by mangled identity.
    # This is a census, not a linker or a proof of reachability. Weak
    # references and weak definitions are reported separately.
    defined=set(); undefined=set(); weak_undefined=set()
    for obj in sorted(opt.objects.glob('*.o')):
        for line in subprocess.check_output(['nm','-P','-g',str(obj)],text=True).splitlines():
            fields=line.split()
            if len(fields)<2: continue
            symbol,kind=fields[:2]
            if kind=='U': undefined.add(symbol)
            elif kind in ('w','v'): weak_undefined.add(symbol)
            else: defined.add(symbol)
    for name,items in [('unresolved-strong',undefined-defined),('unresolved-weak',weak_undefined-defined),('defined',defined)]:
        data=''.join(symbol+'\n' for symbol in sorted(items))
        (opt.objects/(name+'.txt')).write_text(data)
        with (opt.objects/(name+'.demangled.txt')).open('w') as f:
            subprocess.run(['c++filt'],input=data,text=True,stdout=f,check=True)
        print(f'CENSUS {name} {len(items)}',flush=True)
mode=('native-oriented codegen with hosted STL declarations' if opt.hosted_headers else 'freestanding codegen')+' with Linux-configured headers, not native link' if opt.native_candidate else 'hosted '+('objects' if opt.objects else 'syntax')+' only; not a native interpreter build'
print(f'UPSTREAM {sum(results)}/{len(results)} PASS ({mode})',flush=True)
sys.exit(0 if all(results) else 1)
