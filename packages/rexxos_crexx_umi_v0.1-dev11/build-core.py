#!/usr/bin/env python3
"""Compile the pinned upstream rxlean leaf with no OS workers, sockets, reflection, FS or clock."""
import sys, pathlib, subprocess, re, concurrent.futures, os, shlex
src=pathlib.Path(sys.argv[1]).resolve()
out=pathlib.Path(sys.argv[2]).resolve()
out.mkdir(parents=True,exist_ok=True)
try:
    commit=subprocess.check_output(['git','-C',str(src),'rev-parse','HEAD'],text=True,stderr=subprocess.DEVNULL).strip()
except subprocess.CalledProcessError:
    pin=src/'SOURCE_COMMIT'
    if not pin.is_file(): raise
    commit=pin.read_text().strip()
assert commit=='cdeee3f830c87912593ebd64722d1f5ca2a93895',commit
cm=(src/'ports/single-threaded/CMakeLists.txt').read_text()
def section(name): return re.search(r'set\('+name+r'\s+(.*?)\)',cm,re.S).group(1)
vm=section('vm_sources').replace('${_single_interrupt_source}','interpreter/interrupt_single.c').replace('${_single_extra_sources}','').replace('${_single_decimal_sources}',section('_single_decimal_sources')).split()
vm+=['interpreter/rxvml.c','binutils/rxjtable.c']
incs=['interpreter','interpreter/rxvmplugin','assembler','binutils/include','rxpa','platform','third_party/avl_tree','third_party/utf8','interpreter/rxvml','interpreter/rxvmplugin/rxvmplugins/mc_decimal','interpreter/rxvmplugin/rxvmplugins/mc_decimal/decnumber']
vers=(src/'VERSION').read_text().strip()
values={'CREXX_VERSION':vers,'CREXX_VERSION_SOURCE':vers,'CREXX_VERSION_CORE':'1.0.0','CREXX_VERSION_MAJOR':'1','CREXX_VERSION_MINOR':'0','CREXX_VERSION_PATCH':'0','CREXX_VERSION_DISPLAY':vers,'CREXX_BUILD_CHANNEL':'develop','CREXX_BUILD_TIMESTAMP':'reproducible','CREXX_BUILD_COMMIT':commit,'CREXX_BUILD_COMMIT_SHORT':commit[:12]}
template=(src/'cmake/crexx_version.h.in').read_text()
(out/'crexx_version.h').write_text(re.sub(r'@([A-Z_]+)@',lambda m:values[m[1]],template))
defs=['NTHREADED=1','CREXX_VM_HANDLER_PANEL=0','MANUAL_PLUGIN_LINK=1','CREXX_VM_STATIC_ONLY=1','CREXX_VM_PORTABLE_ALLOC=1','CREXX_VM_COMPACT=1','CREXX_VM_SINGLE_THREADED=1','CREXX_VM_NO_SOCKETS=1','CREXX_VM_NO_REFLECTION=1','CREXX_VM_NO_FS_IO=1','CREXX_VM_NO_CLOCK=1','CREXX_STATIC_DECIMAL_PLUGIN_ID=decnumber','CREXX_DECIMAL_BACKEND_NAME="mc_dec64"','RXVM_MEMORY_SLAB_SIZE=4096','RXVM_MEMORY_MAX_STANDARD_SIZE=2048']
flags=['-std=gnu99','-Os','-ffunction-sections','-fdata-sections','-fno-unwind-tables','-fno-asynchronous-unwind-tables','-I'+str(out)]+['-I'+str(src/i) for i in incs]+['-D'+d for d in defs]+shlex.split(os.environ.get('EXTRA_CFLAGS',''))
compiler=os.environ.get('CC','gcc')
(out/'flags.txt').write_text(shlex.join(flags)+'\n')
def build(file):
    obj=out/(file.replace('/','_')+'.o')
    subprocess.run([compiler,*flags,'-c',str(src/file),'-o',str(obj)],check=True)
    return str(obj)
with concurrent.futures.ThreadPoolExecutor(max_workers=4) as p: objs=list(p.map(build,vm))
subprocess.run(['ar','rcs',str(out/'librxlean.a'),*objs],check=True)
print('PASS core compilation:',len(objs),'objects,', (out/'librxlean.a').stat().st_size,'bytes')
