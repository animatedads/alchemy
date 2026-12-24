#!/usr/bin/env python3
"""Relocatable link diagnostic: genuine interpreter objects plus native runtime.
No bootable image, no stub symbols. Reports remaining unresolved dependencies.
"""
import argparse,pathlib,subprocess,sys,hashlib
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('objects',type=pathlib.Path);p.add_argument('out',type=pathlib.Path);p.add_argument('--cxx',default='g++');p.add_argument('--native-file',action='store_true',help='include qualified SysFile adapter from make native-file-check');p.add_argument('--native-catalog',action='store_true',help='include static libraries and resource metadata; implies native-file');p.add_argument('--native-queue',action='store_true',help='include native RexxAPI queues; implies native-catalog');p.add_argument('--native-macro',action='store_true',help='include native macrospace and registration; implies native-queue');p.add_argument('--native-names',action='store_true',help='include virtual name/package adapters; implies native-macro');p.add_argument('--rexxutil-object',type=pathlib.Path,help='replace only RexxUtilCommon with the compiled native profile');p.add_argument('--portable-personality',action='store_true',help='include native regex and fixed locale text adapters');p.add_argument('--native-semaphores',action='store_true',help='include private legacy SysUtils semaphore routines');p.add_argument('--native-ctext',action='store_true',help='include native fixed-locale C helpers and diagnostics');p.add_argument("--native-timers",action="store_true",help="include native Alarm and Ticker typed methods");p.add_argument("--native-calendar",action="store_true",help="include parent-anchored UTC and RexxDateTime adapter");p.add_argument("--native-iterator",action="store_true",help="include native logical slot enumeration");p.add_argument("--native-tree",action="store_true",help="include native virtual TreeFinder platform methods");p.add_argument("--native-lifecycle",action="store_true",help="include private environment and native process identity hooks");p.add_argument("--native-instance",action="store_true",help="include native lifecycle and instance hooks");p.add_argument("--native-stdio",action="store_true",help="include bounded C formatting and console adapter");p.add_argument("--native-strtod",action="store_true",help="include native binary64 parser");p.add_argument("--native-process",action="store_true",help="include legacy random and local process/time adapters");a=p.parse_args()
root=pathlib.Path(__file__).resolve().parent.parent
objects=a.objects.resolve(strict=True);out=a.out.resolve();out.mkdir(parents=True,exist_ok=False)
rows=(objects/'results.tsv').read_text().splitlines()
if not rows or any(not row.startswith('PASS\t') for row in rows): sys.exit('BLOCKED: incomplete upstream compile')
units=[objects/(r.split('\t',1)[1].replace('/','_')+'.o') for r in rows]
if a.rexxutil_object:
    matches=[i for i,x in enumerate(units) if x.name=='interpreter_runtime_RexxUtilCommon.cpp.o']
    if len(matches)!=1: sys.exit('BLOCKED: expected one RexxUtilCommon object')
    units[matches[0]]=a.rexxutil_object.resolve(strict=True)
if not all(x.is_file() for x in units): sys.exit('BLOCKED: missing object')
base=['heap.o','eh-cxx-heap.o','memory-port.o','c_runtime.o','runtime.o','activity.o','switch.o','cxx_guard.o','eh-runtime.o','platform.o','sysactivity.o','saved-image.o','stl-runtime.o','utf8proc.o']
if a.native_file or a.native_catalog or a.native_queue or a.native_macro or a.native_names: base.append('native-file.o')
if a.native_catalog or a.native_queue or a.native_macro or a.native_names: base.extend(['native-filesystem.o','native-library.o'])
if a.native_queue or a.native_macro or a.native_names: base.append('native-queue.o')
if a.native_macro or a.native_names: base.extend(['native-macro.o','native-registration.o'])
if a.native_names: base.extend(['native-names.o','native-package.o'])
if a.portable_personality: base.extend(['portable-text.o','regexp-automaton.o','regexp-dblqueue.o','regexp-rxregexp.o','regexp-catalog.o'])
if a.native_semaphores: base.append('native-semaphore.o')
if a.native_ctext: base.extend(['native-ctext.o','native-diagnostics.o'])
if a.native_timers: base.append('native-timers.o')
if a.native_calendar: base.extend(['native-calendar.o','native-calendar-rexx.o'])
if a.native_iterator: base.append('native-iterator.o')
if a.native_tree: base.append('native-tree.o')
if a.native_lifecycle or a.native_instance: base.append('native-lifecycle.o')
if a.native_instance: base.append('native-instance.o')
if a.native_stdio: base.append('native-stdio.o')
if a.native_strtod: base.append('native-strtod.o')
if a.native_process: base.append('native-process.o')
base=[root/'build'/x for x in base]
if not all(x.is_file() for x in base): sys.exit('BLOCKED: run make all eh-check first')
libs=[subprocess.check_output([a.cxx,'-print-file-name='+name],text=True).strip() for name in ['libstdc++.a','libsupc++.a','libgcc_eh.a','libgcc.a']]
if not all(pathlib.Path(x).is_file() for x in libs): sys.exit('BLOCKED: static libraries unavailable')
with (out/'archives.sha256').open('w') as f:
    for lib in libs:
        with open(lib,'rb') as stream: f.write(hashlib.file_digest(stream,'sha256').hexdigest()+'  '+lib+'\n')
failed=False
for tag,extra in [('native-support',[]),('compiler-archives',['--start-group',*libs,'--end-group'])]:
    dst=out/(tag+'.o'); cmd=['ld','-r','-m','elf_x86_64','-o',str(dst),*map(str,units+base),*extra]
    with (out/(tag+'.log')).open('w') as f: rc=subprocess.run(cmd,stdout=f,stderr=subprocess.STDOUT).returncode
    print(tag,'relocatable link rc',rc,flush=True)
    if rc:
        failed=True
        continue
    for option,suffix in [('-u','undefined'),('-uC','undefined-demangled')]:
        with (out/(tag+'.'+suffix+'.txt')).open('w') as f: subprocess.run(['nm',option,str(dst)],stdout=f,check=True)
    print(tag,'remaining undefined entries',len((out/(tag+'.undefined.txt')).read_text().splitlines()),flush=True)
print('DIAGNOSTIC ONLY: no final link, no interpreter execution')

sys.exit(1 if failed else 0)
