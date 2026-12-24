#!/usr/bin/env python3
"""Compile C fixtures; exercise the virtual API only (never real host I/O)."""
import argparse, concurrent.futures, hashlib, json, os, pathlib, subprocess, sys, tempfile
ROOT=pathlib.Path(__file__).resolve().parent
API=pathlib.Path(os.environ.get("REXXMAS_API_ROOT",ROOT.parent/"api-witness-v01")).resolve()
sys.path.insert(0,str(API))
from build_witnesses import START, LINK, elf_meta
# fixture, scenario, schedule, expected return, file, peer, clock, retained errno
CASES=[
 ('file_copy','normal','',6,'ABCDEF','',0,0),
 ('file_copy','short-read-write','read 1 CAP 2;write 1 CAP 1',6,'ABCDEF','',0,0),
 ('file_copy','retry-interrupted','read 1 ERR 4;write 1 ERR 4',6,'ABCDEF','',0,4),
 ('file_copy','disk-full','write 1 CAP 2;write 2 ERR 28',-13,'AB','',0,28),
 ('file_copy','would-block','read 2 ERR 11',-12,'ABCD','',0,11),
 ('file_copy','open-denied','open 2 ERR 13',-11,'','',0,13),
 ('file_copy','zero-progress','write 1 CAP 0',-14,'','',0,0),
 ('file_copy','early-eof','read 2 EOF 0',4,'ABCD','',0,0),
 ('file_copy','first-open-missing','open 1 ERR 2',-10,'','',0,2),
 ('socket_exchange','normal','',151,'','PIN',0,0),
 ('socket_exchange','short-and-retry','send 1 CAP 1;recv 1 CAP 2;recv 2 ERR 4',151,'','PIN',0,4),
 ('socket_exchange','timeout','poll 1 TIMEOUT 0',-20,'','',50,0),
 ('socket_exchange','connect-denied','connect 1 ERR 111',-21,'','',0,111),
 ('socket_exchange','send-broken','send 1 CAP 1;send 2 ERR 32',-23,'','P',0,32),
 ('socket_exchange','peer-eof','recv 1 CAP 2;recv 2 EOF 0',-24,'','PIN',0,0),
 ('socket_exchange','poll-interrupted','poll 1 ERR 4',-22,'','',0,4),
 ('socket_exchange','socket-resource','socket 1 ERR 24',-19,'','',0,24),
 ('seek','normal','',137,'','',0,0),
 ('seek','seek-fail','lseek 1 ERR 29',-2,'','',0,29),
 ('seek','short-read','read 1 CAP 1',-3,'','',0,0),
 ('exhaust','descriptor-limit','',24,'','',0,24),
 ('invalid_fd','invalid-fd','',9,'','',0,9),
 ('failed_read','success','',65,'','',0,0),
 ('failed_read','interrupted','read 1 ERR 4',-1,'','',0,4),
 ('close_error','normal','',0,'','',0,0),
 ('close_error','synthetic-close-error','close 1 ERR 5',5,'','',0,5),
 ('byte_reader','source-reference','',405,'','',0,0),
 ('byte_reader','source-reference-error','read 2 ERR 4',-5,'','',0,4),
 ('read_preserves','error-no-write','read 1 ERR 4',90,'','',0,4),
 ('read_preserves','eof-no-write','read 1 EOF 0',90,'','',0,0),
 ('read_preserves','success-writes','',66,'','',0,0),
]
def build(name,opt,cc):
    target=ROOT/'images'/name/opt;target.mkdir(parents=True,exist_ok=True);elf=target/'witness.elf'
    with tempfile.TemporaryDirectory() as tmp:
        t=pathlib.Path(tmp)
        (t/'start.s').write_text(START);(t/'link.ld').write_text(LINK)
        for cmd in ([cc,'-std=c17','-'+opt,'-fno-pie','-fno-builtin','-fno-stack-protector','-fcf-protection=none','-mno-sse','-mno-mmx','-mno-80387','-mno-red-zone','-Dmain=witness','-c',ROOT/'fixtures'/f'{name}.c','-o',t/'case.o'],
                    [cc,'-c',ROOT/'io_stubs.s','-o',t/'io.o'],
                    [cc,'-c',API/'api_stubs.s','-o',t/'api.o'],
                    [cc,'-c',t/'start.s','-o',t/'start.o'],
                    ['ld','-m','elf_x86_64','--build-id=none','-T',t/'link.ld',t/'start.o',t/'case.o',t/'io.o',t/'api.o','-o',elf]):
            subprocess.run(cmd,check=True,capture_output=True)
        obj_sha=hashlib.sha256((t/'case.o').read_bytes()).hexdigest()
    c=elf_meta(elf);c['object_sha256']=obj_sha;c['source_sha256']=hashlib.sha256((ROOT/'fixtures'/f'{name}.c').read_bytes()).hexdigest();(target/'contract.json').write_text(json.dumps(c,indent=2)+'\n')
    (target/'disassembly.txt').write_bytes(subprocess.check_output(['objdump','-d','-Mintel',str(elf)]))
    return elf,c
def run(elf,c,script,rexx,branch=''):
    raw=elf.read_bytes();assert hashlib.sha256(raw).hexdigest()==c['sha256']
    lines=[f"{c['entry']} {c['stop_before']} {c['result_address']} 100000",script,branch]
    for s in c['segments']:
        b=raw[s['file_offset']:s['file_offset']+s['file_size']]
        assert hashlib.sha256(b).hexdigest()==s['sha256']
        b+=bytes(s['memory_size']-len(b))
        perm=''.join(ch for bit,ch in [(4,'r'),(2,'w'),(1,'x')] if s['flags']&bit)
        lines.append(f"{s['vaddr']} {perm} {b.hex()}")
    with tempfile.TemporaryDirectory() as tmp:
        p=pathlib.Path(tmp)/'spec.txt';p.write_text('\n'.join(lines)+'\n')
        q=subprocess.run([rexx,str(ROOT/'run_io.rex'),str(p)],capture_output=True,text=True,timeout=60,cwd=ROOT)
    if q.returncode: return dict(outcome='ERROR',reason=q.stdout+q.stderr)
    ll=q.stdout.rstrip('\r\n').split('\n');o=ll[0].split('\t')
    try:
        obs=dict(outcome=o[0],steps=int(o[1]),pc=int(o[2]),image_sha256=c['sha256'])
        if o[0]=='STOP':
            obs.update(value=int.from_bytes(bytes.fromhex(o[3]),'little',signed=True),trace=bytes.fromhex(o[4]).decode(),file=bytes.fromhex(o[5]).decode(),peer=bytes.fromhex(o[6]).decode(),clock=int(o[7]),live=int(o[8]),errno=int(o[9]),rewound=o[10]=='1')
        else:
            obs['reason']=bytes.fromhex(o[3]).decode()
            if o[0]=='REFUSE':obs.update(trace=bytes.fromhex(o[4]).decode(),file=bytes.fromhex(o[5]).decode(),peer=bytes.fromhex(o[6]).decode())
        if branch:
            b=ll[1].split('\t')
            obs['branch']=dict(outcome=b[2],boundary=int(b[1]),value=int.from_bytes(bytes.fromhex(b[3]),'little',signed=True),known=b[4],prior_file=bytes.fromhex(b[5]).decode(),prior_trace=bytes.fromhex(b[6]).decode(),file=bytes.fromhex(b[7]).decode(),live=int(b[8]),trace=bytes.fromhex(b[9]).decode())
        return obs
    except (IndexError,ValueError) as e: return dict(outcome='ERROR',reason=str(e)+': '+q.stdout+q.stderr)
def main():
    p=argparse.ArgumentParser();p.add_argument('--cc',default='gcc');p.add_argument('--rexx',default='rexx');p.add_argument('--jobs',type=int,default=6);p.add_argument('--opts',default='O0,O1,O2,O3,Os');a=p.parse_args()
    opts=a.opts.split(',')
    (ROOT/'evidence').mkdir(exist_ok=True)
    builds={(name,opt):build(name,opt,a.cc) for name in sorted({r[0] for r in CASES}) for opt in opts}
    builds['unknown_write','O0']=build('unknown_write','O0',a.cc)
    builds['heap_read_overflow','O0']=build('heap_read_overflow','O0',a.cc)
    def check(task):
        case,opt=task
        name,label,script,ret,file,peer,clock,errno=case
        elf,c=builds[name,opt]
        o=run(elf,c,script,a.rexx)
        ok=(o.get('outcome')=='STOP' and o.get('pc')==c['stop_before'] and o.get('value')==ret and o.get('file')==file and o.get('peer')==peer and o.get('clock')==clock and o.get('errno')==errno and o.get('live')==0 and o.get('rewound'))
        # Every scenario clause must appear as a committed call with the requested action.
        for clause in filter(None,script.split(';')):
            api,num,action,_=clause.split()
            ok=ok and any(x.split()[:2]==[api,num] and x.split()[-1]==action for x in o.get('trace','').split(';'))
        source=None
        if name=='byte_reader':
            q=subprocess.run([a.rexx,str(ROOT/'source_ref.rex'),str(ROOT/'fixtures'/'byte_reader.c'),'error' if script else 'normal'],capture_output=True,text=True,timeout=30,cwd=ROOT)
            source=q.stdout.strip() if not q.returncode else q.stdout+q.stderr
            ok=ok and source==str(ret)
        return dict(case=name,scenario=label,optimization=opt,schedule=script,expected=dict(value=ret,file=file,peer=peer,clock=clock,errno=errno),observation=o,source_reference=source,passed=bool(ok))
    tasks=[(c,opt) for c in CASES for opt in opts];results=[]
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as ex:
        for r in ex.map(check,tasks):
            results.append(r);print(r['case'],r['scenario'],r['optimization'],'PASS' if r['passed'] else 'FAIL',r['observation'] if not r['passed'] else '',flush=True)
    elf,c=builds['unknown_write','O0'];o=run(elf,c,'',a.rexx)
    ok=o.get('outcome')=='REFUSE' and o.get('reason','').startswith('IO_UNINITIALISED:') and o.get('file')=='' and not any(x.startswith('write ') for x in o.get('trace','').split(';'))
    results.append(dict(case='unknown_write',scenario='refuse-unknown-output-atomic',optimization='O0',observation=o,passed=bool(ok)));print('unknown_write','PASS' if ok else 'FAIL',o,flush=True)
    elf,c=builds['heap_read_overflow','O0'];o=run(elf,c,'',a.rexx)
    ok=o.get('outcome')=='REFUSE' and o.get('reason','').startswith('API_HEAP_BOUNDS:') and not any(x.startswith('read ') for x in o.get('trace','').split(';'))
    results.append(dict(case='heap_read_overflow',scenario='refuse-oversized-destination',optimization='O0',observation=o,passed=bool(ok)));print('heap_read_overflow','PASS' if ok else 'FAIL',o,flush=True)
    elf,c=builds['file_copy',opts[0]];o=run(elf,c,'',a.rexx,'write 1 ERR 28')
    b=o.get('branch',{})
    ok=o.get('value')==6 and o.get('rewound') and b.get('outcome')=='BREAKPOINT' and b.get('value')==-13 and b.get('known')=='1111' and b.get('prior_file')=='' and b.get('file')=='' and b.get('live')==0 and 'write 1' not in b.get('prior_trace','') and any(x.startswith('write 1 ') and x.endswith('ERR') for x in b.get('trace','').split(';'))
    results.append(dict(case='file_copy',scenario='same-machine-rebranch',optimization=opts[0],observation=o,passed=bool(ok)));print('same-machine-rebranch','PASS' if ok else 'FAIL',b,flush=True)
    (ROOT/'evidence'/'io-observations.jsonl').write_text(''.join(json.dumps(r,sort_keys=True)+'\n' for r in results))
    summary=dict(tests=len(results),passed=sum(r['passed'] for r in results),failed=sum(not r['passed'] for r in results),machine_steps=sum(r['observation'].get('steps',0) for r in results))
    (ROOT/'evidence'/'summary.json').write_text(json.dumps(summary,indent=2)+'\n');print(summary,flush=True)
    return int(summary['failed']!=0)
if __name__=='__main__':raise SystemExit(main())
