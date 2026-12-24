#!/usr/bin/env python3
"""Compile fault fixtures for the virtual machine only; never run UB natively."""
import argparse, json, pathlib, subprocess, tempfile, os
from build_witnesses import ROOT, START, LINK, elf_meta
from run_machine import run
DEFINED=[
 ('two_malloc','none',0,15),('two_malloc','malloc',1,-1),('two_malloc','malloc',2,-2),
 ('realloc_failure','none',0,40),('realloc_failure','realloc',1,39),
 ('calloc_failure','none',0,0),('calloc_failure','calloc',1,-1)]
REFUSE=[
 ('heap_oob','API_HEAP_BOUNDS','UB_BOUNDS'),
 ('heap_expired','API_USE_AFTER_FREE','UB_DANGLING'),
 ('double_free','API_DOUBLE_FREE','UB_DOUBLE_FREE'),
 ('heap_uninit','OBSERVATION_UNINITIALISED','UB_UNINITIALIZED'),
 ('overlap','API_MEMCPY_OVERLAP','UB_OVERLAP'),
 ('invalid_free','API_INVALID_FREE','UB_INVALID_FREE'),
 ('string_uninit','API_UNINITIALISED','UB_UNINITIALIZED')]
def build(name, cc):
    dest=ROOT/'fixture-images'/name
    dest.mkdir(parents=True,exist_ok=True)
    elf=dest/'witness.elf'
    with tempfile.TemporaryDirectory() as td:
        t=pathlib.Path(td)
        (t/'start.s').write_text(START);(t/'link.ld').write_text(LINK)
        for cmd in ([cc,'-std=c17','-O0','-fno-builtin','-fno-pie','-fno-stack-protector','-fcf-protection=none','-mno-sse','-mno-mmx','-mno-80387','-mno-red-zone','-Dmain=witness','-c',ROOT/'fixtures'/f'{name}.c','-o',t/'case.o'],
                    [cc,'-c',ROOT/'api_stubs.s','-o',t/'api.o'],
                    [cc,'-c',t/'start.s','-o',t/'start.o'],
                    ['ld','-m','elf_x86_64','--build-id=none','-T',t/'link.ld',t/'start.o',t/'case.o',t/'api.o','-o',elf]):
            subprocess.run(cmd,check=True,capture_output=True)
    c=elf_meta(elf)
    (dest/'contract.json').write_text(json.dumps(c,indent=2)+'\n')
    return dict(case=name+'.c',optimization='O0',image_sha256=c['sha256'],image=str(elf.relative_to(ROOT)))
def source(name,rexx,fail,ordinal):
    p=subprocess.run([rexx,str(ROOT/'source_fault.rex'),str(ROOT/'fixtures'/f'{name}.c'),fail,str(ordinal)],capture_output=True,text=True,timeout=30)
    if p.returncode: raise RuntimeError(p.stdout+p.stderr)
    return p.stdout.strip()
def main():
    p=argparse.ArgumentParser();p.add_argument('--rexx',default='rexx');p.add_argument('--cc',default='gcc');a=p.parse_args()
    rows={name:build(name,a.cc) for name in sorted({x[0] for x in DEFINED+REFUSE})}
    bad=0
    with (ROOT/'evidence'/'fault-observations.jsonl').open('w') as f:
        for name,fail,n,expected in DEFINED:
            s=source(name,a.rexx,fail,n)
            o=run(rows[name],a.rexx,100000,'oorexx_asm_machine_v0.1-dev1',fail,n)
            actual=int.from_bytes(bytes.fromhex(o['result_hex']),'little',signed=True) if o['outcome']=='STOP' else None
            ok=(actual==expected and s==f'RETURN {expected} 0' and o.get('rewind_verified') and o.get('live_blocks')==0)
            if fail!='none':
                ok=ok and any(x.split()[0:2]==[fail,str(n)] and x.split()[-1]=='1' and x.split()[-2]=='0' for x in o.get('api_trace','').split(';'))
            rec=dict(kind='injection',source=s,expected=expected,observation=o,passed=bool(ok))
            f.write(json.dumps(rec,sort_keys=True)+'\n');print(name,fail,n,'PASS' if ok else 'FAIL',s,actual,o.get('reason',''))
            bad+=not ok
        for name,machine_reason,source_reason in REFUSE:
            s=source(name,a.rexx,'none',0)
            o=run(rows[name],a.rexx,100000,'oorexx_asm_machine_v0.1-dev1')
            ok=o['outcome']=='REFUSE' and o.get('reason','').startswith(machine_reason+':') and s.startswith('REFUSE '+source_reason+':')
            f.write(json.dumps(dict(kind='refusal',source=s,expected_machine=machine_reason,expected_source=source_reason,observation=o,passed=bool(ok)),sort_keys=True)+'\n')
            print(name,'PASS' if ok else 'FAIL',s,o.get('reason',''))
            bad+=not ok
    row=rows['two_malloc']; elf=ROOT/row['image']; raw=elf.read_bytes()
    c=json.loads(elf.with_name('contract.json').read_text())
    lines=[f"{c['entry']} {c['stop_before']} {c['result_address']} 100000"]
    for seg in c['segments']:
        b=raw[seg['file_offset']:seg['file_offset']+seg['file_size']]+bytes(seg['memory_size']-seg['file_size'])
        perm=''.join(ch for bit,ch in [(4,'r'),(2,'w'),(1,'x')] if seg['flags']&bit)
        lines.append(f"{seg['vaddr']} {perm} {b.hex()}")
    with tempfile.TemporaryDirectory() as td:
        target=pathlib.Path(td)/'branch.txt';target.write_text('\n'.join(lines)+'\n')
        q=subprocess.run([a.rexx,str(ROOT/'run_branch.rex'),str(target)],capture_output=True,text=True,timeout=30)
        print(q.stdout,q.stderr,end='')
        (ROOT/'evidence'/'rebranch.txt').write_text(q.stdout+q.stderr)
        bad+=q.returncode!=0
    print(f'{len(DEFINED)+len(REFUSE)} cases plus branch, {bad} failures')
    return int(bad!=0)
if __name__=='__main__':raise SystemExit(main())
