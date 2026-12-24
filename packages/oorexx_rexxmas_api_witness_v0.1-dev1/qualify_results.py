#!/usr/bin/env python3
"""Validate machine observations against immutable image contracts.
Does not execute an emulator; missing observations remain pending.
"""
import argparse, collections, hashlib, json, pathlib, re, sys
ROOT=pathlib.Path(__file__).resolve().parent

def read_jsonl(path):
    if path is None: return []
    with path.open() as f: return [json.loads(line) for line in f if line.strip()]
def key(r): return (r['case'],r['optimization'])
def qualify(matrix, observations, root=ROOT):
    index={}
    for r in observations:
        k=key(r)
        if k in index: raise ValueError('duplicate machine observation '+str(k))
        index[k]=r
    results=[]
    seen=set()
    for row in matrix:
        k=key(row); seen.add(k)
        if row['image_status']!='READY':
            if k in index: raise ValueError('observation for unbuilt image '+str(k))
            results.append(dict(case=k[0],optimization=k[1],verdict='NOT_BUILT')); continue
        elf=root/row['image']; contract=json.loads(elf.with_name('contract.json').read_text()); raw=elf.read_bytes()
        digest=hashlib.sha256(raw).hexdigest()
        if digest!=contract['sha256'] or digest!=row['image_sha256'] or key(contract)!=k: raise ValueError('image/contract identity mismatch '+str(k))
        for seg in contract['segments']:
            chunk=raw[seg['file_offset']:seg['file_offset']+seg['file_size']]
            if len(chunk)!=seg['file_size'] or hashlib.sha256(chunk).hexdigest()!=seg['sha256']: raise ValueError('segment mismatch '+str(k))
        o=index.get(k)
        base=dict(case=k[0],optimization=k[1],image_sha256=digest)
        if o is None: results.append(dict(**base,verdict='PENDING')); continue
        if o.get('image_sha256')!=digest: raise ValueError('observation is for different binary '+str(k))
        if not isinstance(o.get('machine_revision'),str) or not o['machine_revision'].strip(): raise ValueError('missing machine revision '+str(k))
        if type(o.get('steps')) is not int or o['steps']<0: raise ValueError('invalid steps '+str(k))
        base.update(machine_revision=o['machine_revision'],steps=o['steps'])
        outcome=o.get('outcome')
        if outcome in ('REFUSE','LIMIT','ERROR'):
            results.append(dict(**base,verdict='MACHINE_'+outcome,reason=o.get('reason',''))); continue
        if outcome!='STOP': raise ValueError('unrecognised outcome '+str(k))
        if type(o.get('pc')) is not int or o['pc']!=contract['stop_before']:
            results.append(dict(**base,verdict='WRONG_STOP_PC',actual_pc=o.get('pc'),expected_pc=contract['stop_before'])); continue
        h=o.get('result_hex'); output=o.get('stdout_hex')
        if not isinstance(h,str) or not re.fullmatch(r'[0-9a-fA-F]{8}',h): raise ValueError('result must contain four memory bytes '+str(k))
        if not isinstance(output,str) or not re.fullmatch(r'(?:[0-9a-fA-F]{2})*',output): raise ValueError('invalid stdout hex '+str(k))
        value=int.from_bytes(bytes.fromhex(h),'little',signed=True)
        if row['native_status']!='AGREE': verdict='BASELINE_DISAGREES'
        elif value!=row['expected'] or output.lower()!=row['native_stdout_hex']: verdict='MACHINE_DIFFERS'
        else: verdict='THREE_WAY_AGREE'
        results.append(dict(**base,verdict=verdict,machine_value=value,expected=row['expected'],stdout_hex=output))
    if set(index)-seen: raise ValueError('unknown image observations '+str(set(index)-seen))
    return results

def main():
    p=argparse.ArgumentParser();p.add_argument('--observations',type=pathlib.Path);p.add_argument('--require-complete',action='store_true',help='fail when any READY image lacks a machine observation');p.add_argument('--output',type=pathlib.Path,default=ROOT/'evidence'/'machine-verdicts.jsonl');a=p.parse_args()
    rows=qualify(read_jsonl(ROOT/'evidence'/'matrix.jsonl'),read_jsonl(a.observations))
    a.output.write_text(''.join(json.dumps(r,sort_keys=True)+'\n' for r in rows)); summary=dict(collections.Counter(r['verdict'] for r in rows));print(json.dumps(summary,indent=2))
    return int(any(r['verdict'] not in ('THREE_WAY_AGREE','PENDING','NOT_BUILT') or (a.require_complete and r['verdict']=='PENDING') for r in rows))
if __name__=='__main__':sys.exit(main())
