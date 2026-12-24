#!/usr/bin/env python3
"""Run exact READY ELF images on the accepted ooRexx assembly machine."""
import argparse, concurrent.futures, hashlib, json, os, pathlib, subprocess, tempfile
from qualify_results import ROOT, read_jsonl, qualify

def run(row, rexx, budget, revision, fail_name="none", fail_ordinal=0):
    elf=ROOT/row['image']; raw=elf.read_bytes()
    c=json.loads(elf.with_name('contract.json').read_text())
    assert hashlib.sha256(raw).hexdigest()==c['sha256']==row['image_sha256']
    lines=[f"{c['entry']} {c['stop_before']} {c['result_address']} {budget} {fail_name} {fail_ordinal}"]
    for s in c['segments']:
        b=raw[s['file_offset']:s['file_offset']+s['file_size']]
        assert hashlib.sha256(b).hexdigest()==s['sha256']
        b+=bytes(s['memory_size']-len(b))
        perm=''.join(ch for bit,ch in [(4,'r'),(2,'w'),(1,'x')] if s['flags']&bit)
        lines.append(f"{s['vaddr']} {perm} {b.hex()}")
    obs=dict(injection={'name':fail_name,'ordinal':fail_ordinal},case=row['case'],optimization=row['optimization'],image_sha256=c['sha256'],machine_revision=revision,steps=0,stack_policy='machine-native 64 KiB stack, RSP top 0x7FFFFFFF0000; DF=0')
    with tempfile.TemporaryDirectory() as t:
        p=pathlib.Path(t)/'image.txt';p.write_text('\n'.join(lines)+'\n')
        try:
            r=subprocess.run([rexx,str(ROOT/'run_image.rex'),str(p)],cwd=ROOT,capture_output=True,timeout=60)
            if r.returncode: raise ValueError((r.stdout+r.stderr).decode(errors='replace'))
            o=r.stdout.decode().rstrip('\r\n').split('\t')
            obs.update(outcome=o[0],steps=int(o[1]),pc=int(o[2]))
            if o[0]=='STOP': obs.update(result_hex=o[3].lower(),stdout_hex=o[4].lower(),api_trace=bytes.fromhex(o[5]).decode(),rewind_verified=(o[6]=='1'),live_blocks=int(o[7]))
            else:
                obs['reason']=bytes.fromhex(o[3]).decode(errors='replace')
                if o[0]=='REFUSE': obs.update(api_trace=bytes.fromhex(o[4]).decode(),live_blocks=int(o[5]))
        except (ValueError,IndexError,subprocess.TimeoutExpired) as e:
            obs.update(outcome='ERROR',reason=str(e))
    return obs

def main():
    p=argparse.ArgumentParser();p.add_argument('--rexx',default='rexx');p.add_argument('--revision',required=True);p.add_argument('--jobs',type=int,default=4);p.add_argument('--budget',type=int,default=500000);p.add_argument('--limit',type=int);p.add_argument('--fail-name',default='none');p.add_argument('--fail-ordinal',type=int,default=0);p.add_argument('--output',type=pathlib.Path,default=ROOT/'evidence/machine-observations.jsonl');a=p.parse_args()
    rows=[r for r in read_jsonl(ROOT/'evidence/matrix.jsonl') if r['image_status']=='READY']
    if a.limit: rows=rows[:a.limit]
    with concurrent.futures.ThreadPoolExecutor(max_workers=a.jobs) as ex:
        with a.output.open('w') as f:
            for o in ex.map(lambda r:run(r,a.rexx,a.budget,a.revision,a.fail_name,a.fail_ordinal),rows): f.write(json.dumps(o,sort_keys=True)+'\n');f.flush()
if __name__=='__main__':main()
