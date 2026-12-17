"""Inventory installed static CPython archive; no claims about final link closure."""
import collections, hashlib, json, pathlib, subprocess, sys, sysconfig
archive=pathlib.Path(sys.argv[1] if len(sys.argv)>1 else pathlib.Path(sysconfig.get_config_var('LIBPL')) / sysconfig.get_config_var('LIBRARY')).resolve()
def nm(*flags): return subprocess.check_output(['nm','-g','-P',*flags,str(archive)],text=True,stderr=subprocess.DEVNULL)
def names(txt):
    out=[]
    for line in txt.splitlines():
        p=line.split()
        if len(p)>=2 and len(p[1])==1 and not p[0].endswith(':'):out.append((p[0],p[1]))
    return out
symbols=names(nm('--defined-only')); defs={s for s,t in symbols if t not in ('U','w','v')}
refs=names(nm('--undefined-only')); strong={s for s,t in refs if t=='U'}-defs; weak={s for s,t in refs if t in ('w','v')}-defs
members=subprocess.check_output(['ar','t',str(archive)],text=True).splitlines()
report={'archive':str(archive),'sha256':hashlib.file_digest(archive.open('rb'),'sha256').hexdigest(),'bytes':archive.stat().st_size,'members':len(members),'defined_global_names':len(defs),'external_strong_count':len(strong),'external_weak_count':len(weak),'external_strong':sorted(strong),'external_weak':sorted(weak),'scope':'Union across all archive members, subtracting internal global definitions. Includes optional modules; not a selected link closure or freestanding port.'}
print(json.dumps(report,indent=2))
