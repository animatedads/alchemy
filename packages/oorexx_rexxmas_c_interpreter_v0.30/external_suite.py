"""Run unmodified external c-testsuite cases directly, without a compiler.
Usage: python3 external_suite.py /path/to/c-testsuite [report.json]
Or pass a JSON file containing path/source/expected/tags records.
"""
import concurrent.futures, json, os, pathlib, subprocess, sys, tempfile, hashlib
root=pathlib.Path(sys.argv[1])
if root.is_file():
    cases=json.loads(root.read_text())
else:
    cases=[dict(path=str(p.relative_to(root)), source=p.read_text(),expected=p.with_suffix('.c.expected').read_text(),tags=p.with_suffix('.c.tags').read_text()) for p in sorted((root/'tests/single-exec').glob('*.c')) if p.with_suffix('.c.expected').exists() and p.with_suffix('.c.tags').exists()]
def run(c):
    r={k:c[k] for k in ('path','tags')}
    r['source_sha256']=hashlib.sha256(c['source'].encode()).hexdigest()
    r['expected_sha256']=hashlib.sha256(c['expected'].encode()).hexdigest()
    if not ('portable' in c['tags'].split() or 'arch-x86_64' in c['tags'].split()):
        r['status']='SKIP_PROFILE'; return r
    with tempfile.TemporaryDirectory() as td:
        p=pathlib.Path(td)/'test.c'; p.write_text(c['source'])
        try:
            a=subprocess.run(['rexx','witness.rex',str(p)],capture_output=True,timeout=20)
            parts=a.stdout.decode(errors='replace').strip('\n').split('\t')
            if parts[0]=='RETURN' and len(parts)==3:
                actual=bytes.fromhex(parts[2])
                r.update(status='AGREE' if a.returncode==0 and parts[1]=='0' and actual==c['expected'].encode() and not a.stderr else 'WRONG',returned=parts[1],actual_hex=actual.hex())
            elif parts[0]=='REFUSE' and len(parts)==5:
                r.update(status='HARNESS_ERROR' if parts[1]=='HOST_ERROR' else 'REFUSE',category=parts[1],line=parts[2],message=bytes.fromhex(parts[4]).decode(errors='replace'))
            else: r.update(status='HARNESS_ERROR',returncode=a.returncode,output=a.stdout.decode(errors='replace')[:500],stderr=a.stderr.decode(errors='replace')[:500])
        except subprocess.TimeoutExpired: r['status']='TIMEOUT'
        except ValueError as e: r.update(status='HARNESS_ERROR',error=str(e))
    return r
with concurrent.futures.ThreadPoolExecutor(max_workers=int(os.getenv("C_SUITE_WORKERS","8"))) as pool: results=list(pool.map(run,sorted(cases,key=lambda c:c['path'])))
from collections import Counter
print(dict(Counter(r['status'] for r in results)))
for r in results:
    if r['status'] not in ('AGREE','SKIP_PROFILE'): print(r['path'],r['status'],r.get('message',r.get('returned','')),r.get('actual_hex',''))
if len(sys.argv)>2: pathlib.Path(sys.argv[2]).write_text(json.dumps(results,indent=2)+'\n')
