#!/usr/bin/env python3
"""Build and observe defined C witnesses. Never execute REFUSE manifest rows."""
import argparse, concurrent.futures, csv, hashlib, json, os, pathlib, re, struct, subprocess, tempfile
ROOT=pathlib.Path(__file__).resolve().parent
CROOT=pathlib.Path(os.environ.get('REXXMAS_C_ROOT',str(ROOT))).resolve()
OPTS=('O0','O1','O2','O3','Os')
FLAGS=['-std=c17','-pedantic-errors','-fno-pie','-fno-stack-protector','-fcf-protection=none','-fno-asynchronous-unwind-tables','-mno-red-zone','-Dmain=witness']
START=''' .section .text.start,"ax",@progbits
.globl _start,rexxmas_done
_start:
 call witness
 mov %eax,rexxmas_result(%rip)
rexxmas_done:
 ud2
.section .data.result,"aw",@progbits
.globl rexxmas_result
.balign 4
rexxmas_result: .long 0x5a5a5a5a
.section .note.GNU-stack,"",@progbits
'''
LINK='''ENTRY(_start)
PHDRS { text PT_LOAD FLAGS(5); data PT_LOAD FLAGS(6); }
SECTIONS {
 . = 0x400000;
 .text : { *(.text.start) *(.text .text.*) } :text
 .rodata : { *(.rodata .rodata.*) } :text
 . = ALIGN(0x1000);
 .data : { *(.data.result) *(.data .data.*) } :data
 .bss : { *(.bss .bss.*) *(COMMON) } :data
 /DISCARD/ : { *(.comment) *(.note*) *(.eh_frame*) }
}
'''
WRAPPER='''#include <stdio.h>
int witness(void);
int main(void){int value=witness(); fprintf(stderr,"REXXMAS_RETURN=%d\\n",value); return 0;}
'''
def sha(b): return hashlib.sha256(b).hexdigest()
def run(args, cwd=ROOT, timeout=20):
    try:
        p=subprocess.run([str(a) for a in args],cwd=cwd,capture_output=True,timeout=timeout,env=os.environ.copy())
        return p.returncode,p.stdout,p.stderr
    except subprocess.TimeoutExpired: return 124,b'',b'TIMEOUT'
def elf_meta(path):
    b=path.read_bytes()
    if b[:6]!=b'\x7fELF\x02\x01': raise ValueError('not ELF64 little endian')
    typ,machine,ver,entry,phoff,shoff,flags,ehsize,phentsize,phnum,*_=struct.unpack_from('<HHIQQQIHHHHHH',b,16)
    if (typ,machine)!=(2,62) or phentsize!=56: raise ValueError('not fixed x86-64 ET_EXEC')
    seg=[]
    for i in range(phnum):
        ptype,pflags,offset,vaddr,paddr,filesz,memsz,align=struct.unpack_from('<IIQQQQQQ',b,phoff+i*phentsize)
        if ptype!=1: raise ValueError('unexpected program header')
        if filesz>memsz or offset+filesz>len(b): raise ValueError('bad segment extent')
        if memsz==0: continue
        seg.append(dict(vaddr=vaddr,file_offset=offset,file_size=filesz,memory_size=memsz,flags=pflags,sha256=sha(b[offset:offset+filesz])))
    rc,out,err=run(['nm','-n',path]); assert rc==0,err
    syms={words[2]:int(words[0],16) for line in out.decode().splitlines() if len(words:=line.split())==3 and re.fullmatch('[0-9a-fA-F]+',words[0])}
    assert syms['_start']==entry
    assert any(s['vaddr']<=syms['rexxmas_done']<s['vaddr']+s['memory_size'] and s['flags']&1 for s in seg)
    assert any(s['vaddr']<=syms['rexxmas_result'] and syms['rexxmas_result']+4<=s['vaddr']+s['memory_size'] and s['flags']&2 for s in seg)
    return dict(sha256=sha(b),entry=entry,stop_before=syms['rexxmas_done'],result_address=syms['rexxmas_result'],result_width=4,result_signed=True,stack_base=0x6fff0000,stack_size=0x10000,initial_rsp=0x70000000,initial_registers={'RSP':0x70000000},segments=seg)
def source_run(case,rexx):
    rc,out,err=run([rexx,'witness.rex','shared/'+case],cwd=CROOT,timeout=45)
    parts=out.decode(errors='replace').rstrip('\r\n').split('\t')
    if rc==0 and len(parts)==3 and parts[0]=='RETURN': return dict(source_status='RETURN',source_value=int(parts[1]),source_stdout_hex=parts[2].lower())
    return dict(source_status='ERROR',source_message=(out+err).decode(errors='replace'))
def build_case(case,expected,opt,source,cc):
    row=dict(case=case,expected=expected,optimization=opt,source_sha256=sha((CROOT/'shared'/case).read_bytes()),**source,machine_status='PENDING_UNAVAILABLE')
    target=ROOT/'images'/pathlib.Path(case).stem/opt
    target.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        t=pathlib.Path(tmp); obj=t/'case.o'; exe=t/'native'; elf=target/'witness.elf'
        (t/'wrapper.c').write_text(WRAPPER); (t/'start.s').write_text(START); (t/'link.ld').write_text(LINK)
        rc,out,err=run([cc,*FLAGS,'-'+opt,'-c',CROOT/'shared'/case,'-o',obj]); row['compile_status']='OK' if rc==0 else 'FAILED'; row['compile_diagnostic']=err.decode(errors='replace')
        if rc: row.update(native_status='NOT_BUILT',image_status='NOT_BUILT'); return row
        row['object_sha256']=sha(obj.read_bytes())
        rc,out,err=run([cc,'-no-pie',t/'wrapper.c',obj,'-o',exe]); row['native_link_diagnostic']=err.decode(errors='replace')
        if rc: row['native_status']='LINK_FAILED'
        else:
            rc,out,err=run([exe],timeout=5)
            m=re.fullmatch(rb'REXXMAS_RETURN=(-?\d+)\n',err)
            row.update(native_rc=rc,native_stdout_hex=out.hex(),native_stderr=err.decode(errors='replace'))
            if rc!=0 or not m: row['native_status']='EXECUTION_ERROR'
            else:
                v=int(m[1]); row['native_value']=v
                row['native_status']='AGREE' if source.get('source_value')==expected==v and source.get('source_stdout_hex')==out.hex() else 'DIFFER'
        rc,out,err=run([cc,'-c',t/'start.s','-o',t/'start.o']); assert rc==0,err
        rc,out,err=run([cc,'-c',ROOT/'api_stubs.s','-o',t/'api.o']); assert rc==0,err
        rc,out,err=run(['ld','-m','elf_x86_64','--build-id=none','-T',t/'link.ld',t/'start.o',obj,t/'api.o','-o',elf]); row['image_link_diagnostic']=err.decode(errors='replace')
        if rc: row['image_status']='LINK_DEPENDENCY_OR_ERROR'; row['machine_status']='NOT_BUILT'
        else:
            meta=elf_meta(elf); meta.update(case=case,optimization=opt,expected=expected,source_sha256=row['source_sha256'],object_sha256=row['object_sha256'],native_value=row.get('native_value'),native_stdout_hex=row.get('native_stdout_hex'))
            (target/'contract.json').write_text(json.dumps(meta,indent=2)+'\n'); row['image_status']='READY'; row['image']=str(elf.relative_to(ROOT)); row['image_sha256']=meta['sha256']
            _,out,_=run(['objdump','-d','-Mintel',elf]); (target/'disassembly.txt').write_bytes(out)
        return row
def main():
    p=argparse.ArgumentParser();p.add_argument('--rexx',required=True);p.add_argument('--cc',default='gcc');p.add_argument('--jobs',type=int,default=4);p.add_argument('--limit',type=int);p.add_argument('--prior-matrix',type=pathlib.Path,required=True);a=p.parse_args()
    cases=[]
    for row in csv.reader((CROOT/'shared/manifest.tsv').open(),delimiter='\t'):
        if row[1]=='RETURN': cases.append((row[0],int(row[2])))
    prior=[json.loads(l) for l in a.prior_matrix.read_text().splitlines()]
    blocked={(r['case'],r['optimization']) for r in prior if r['image_status']=='LINK_DEPENDENCY_OR_ERROR'}
    cases=[(case,expected) for case,expected in cases if any((case,o) in blocked for o in OPTS)]
    if a.limit: cases=cases[:a.limit]
    (ROOT/'evidence').mkdir(exist_ok=True)
    _,compiler,_=run([a.cc,'--version']); (ROOT/'evidence/compiler.txt').write_bytes(compiler)
    sources={}
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as pool:
        for (case,_),result in zip(cases,pool.map(lambda ce:source_run(ce[0],a.rexx),cases)): sources[case]=result
        tasks=[(case,expected,opt,sources[case],a.cc) for case,expected in cases for opt in OPTS if (case,opt) in blocked]
        rows=[]
        for i,r in enumerate(pool.map(lambda args:build_case(*args),tasks),1):
            rows.append(r)
            if i%100==0: print(f'{i}/{len(tasks)}',flush=True)
    (ROOT/'evidence/matrix.jsonl').write_text(''.join(json.dumps(r,sort_keys=True)+'\n' for r in rows))
    from collections import Counter
    summary=dict(cases=len(cases),rows=len(rows),native=dict(Counter(r['native_status'] for r in rows)),images=dict(Counter(r['image_status'] for r in rows)),machine=dict(Counter(r['machine_status'] for r in rows)),source=dict(Counter(s['source_status'] for s in sources.values())))
    (ROOT/'evidence/summary.json').write_text(json.dumps(summary,indent=2)+'\n'); print(json.dumps(summary,indent=2))
    return int(any(r['native_status']!='AGREE' for r in rows))
if __name__=='__main__': raise SystemExit(main())
