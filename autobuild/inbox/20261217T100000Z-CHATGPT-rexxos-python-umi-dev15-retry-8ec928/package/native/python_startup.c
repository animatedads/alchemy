/* Architecture Tom Dyer. Native lifecycle implementation using genuine
 * CPython configuration/allocator/frozen-module API (not a fake evaluator).
 * Full target build must use its own source-built exact Python.h. Host
 * commissioning may use the exact v3.13.5 public-layout shim only. */
#ifdef PYUMI_HOST_EXACT_ABI_WITNESS
#include "host_3135_abi.h"
#else
#define PY_SSIZE_T_CLEAN
#include <Python.h>
#if PY_VERSION_HEX != 0x030d05f0
#error "This startup profile requires CPython 3.13.5"
#endif
#if defined(Py_GIL_DISABLED) || defined(Py_DEBUG) || defined(Py_STATS) || defined(MS_WINDOWS)
#error "Unqualified CPython config"
#endif
#endif
#include "python_startup.h"
#include "arena.h"
#ifdef PYUMI_NATIVE_MEMORY_ABI
#include "memory_abi.h"
#endif
#ifdef PYUMI_NATIVE_PC_SERVICES
#include "pc_services.h"
#include <unistd.h>
#include <string.h>
extern int pyumi_stdio_init(void);
static void diagnostic(const char *s){if(s){(void)write(2,s,strlen(s));(void)write(2,"\n",1);}}
#endif
#ifdef PYUMI_ROM1
extern int pyumi_rom1_init(void);
#endif
#ifdef PYUMI_ROM2
extern int pyumi_rom2_init(void);
#endif
#include "bootstrap.h"
#include "startup-frozen.h"
#ifndef PYUMI_HEAP_BYTES
#define PYUMI_HEAP_BYTES (16u*1024u*1024u)
#endif
static _Alignas(16) unsigned char heap[PYUMI_HEAP_BYTES];
static umi_arena arena;
static unsigned phase;
static PyObject *owned;
enum { NEW, STARTING, RUNNING, STOPPED, FAILED };
static int version_ok(void){
    const char *v=Py_GetVersion(), *need="3.13.5 ";
    for(;*need;need++,v++)if(*v!=*need)return 0;
    return 1;
}
static void *refuse(void){
    phase=FAILED;
    /* A partially initialized guest must retire; do not retry initialization
       or rebind allocator state. On a fully initialized interpreter clean up. */
    if(Py_IsInitialized()){
        PyErr_Clear();
        if(owned){Py_DecRef(owned);owned=0;}
        (void)Py_FinalizeEx();
    }
    return 0;
}
void *pyumi_native_start(void){
    if(phase!=NEW||Py_IsInitialized()||!version_ok())return 0;
    phase=STARTING;
#ifdef PYUMI_NATIVE_PC_SERVICES
    if(!pyumi_stdio_init())return refuse();
    if(!pyumi_pc_clock_init()||!pyumi_pc_entropy_available()){diagnostic("PC clock/entropy refused");return refuse();}
#endif
    if(!umi_arena_init(&arena,heap,sizeof heap))return refuse();
#ifdef PYUMI_NATIVE_MEMORY_ABI
    if(!pyumi_bind_memory_abi(&arena))return refuse();
#endif
    #ifdef PYUMI_ROM1
    if(!pyumi_rom1_init()){diagnostic("ROM1 admission refused");return refuse();}
#endif
#ifdef PYUMI_ROM2
    if(!pyumi_rom2_init()){diagnostic("ROM2 admission refused");return refuse();}
#endif
    PyMemAllocatorEx a={.ctx=&arena,.malloc=umi_alloc,.calloc=umi_calloc,.realloc=umi_realloc,.free=umi_free};
    PyMem_SetAllocator(PYMEM_DOMAIN_RAW,&a);
    PyMem_SetAllocator(PYMEM_DOMAIN_MEM,&a);
    PyMem_SetAllocator(PYMEM_DOMAIN_OBJ,&a);
    PyImport_FrozenModules=umi_frozen;
    PyPreConfig pre;PyPreConfig_InitIsolatedConfig(&pre);
    pre.configure_locale=0;pre.utf8_mode=1;pre.allocator=PYMEM_ALLOCATOR_NOT_SET;
    PyStatus status=Py_PreInitialize(&pre);
    if(PyStatus_Exception(status)){
#ifdef PYUMI_NATIVE_PC_SERVICES
        diagnostic(status.func);diagnostic(status.err_msg);
#endif
        return refuse();
    }
    PyConfig cfg;PyConfig_InitIsolatedConfig(&cfg);
    cfg.site_import=0;cfg.user_site_directory=0;cfg.write_bytecode=0;
    cfg.install_signal_handlers=0;cfg.parse_argv=0;cfg.use_frozen_modules=1;
    cfg.module_search_paths_set=1;cfg.configure_c_stdio=0;cfg.pathconfig_warnings=0;
    /* No fixed hash seed in production; the port must provide real entropy.
       Linux host witness has system entropy. */
    status=PyConfig_SetString(&cfg,&cfg.program_name,L"python-umi");
    if(!PyStatus_Exception(status))status=PyConfig_SetString(&cfg,&cfg.home,L"/umi-rom");
    if(!PyStatus_Exception(status))status=PyConfig_SetString(&cfg,&cfg.filesystem_encoding,L"utf-8");
    if(!PyStatus_Exception(status))status=PyConfig_SetString(&cfg,&cfg.filesystem_errors,L"surrogateescape");
    #ifdef PYUMI_NATIVE_PC_SERVICES
    if(!PyStatus_Exception(status))status=PyConfig_SetString(&cfg,&cfg.executable,L"/umi-rom/python-umi");
    if(!PyStatus_Exception(status))status=PyConfig_SetString(&cfg,&cfg.base_executable,L"/umi-rom/python-umi");
    if(!PyStatus_Exception(status))status=PyConfig_SetString(&cfg,&cfg.prefix,L"/umi-rom");
    if(!PyStatus_Exception(status))status=PyConfig_SetString(&cfg,&cfg.base_prefix,L"/umi-rom");
    if(!PyStatus_Exception(status))status=PyConfig_SetString(&cfg,&cfg.exec_prefix,L"/umi-rom");
    if(!PyStatus_Exception(status))status=PyConfig_SetString(&cfg,&cfg.base_exec_prefix,L"/umi-rom");
    if(!PyStatus_Exception(status))status=PyConfig_SetString(&cfg,&cfg.stdlib_dir,L"/umi-rom");
#endif
    if(!PyStatus_Exception(status))status=Py_InitializeFromConfig(&cfg);
    PyConfig_Clear(&cfg);
    if(PyStatus_Exception(status)){
#ifdef PYUMI_NATIVE_PC_SERVICES
        diagnostic(status.func);diagnostic(status.err_msg);
#endif
        return refuse();
    }
    PyObject *code=Py_CompileString((const char*)bootstrap,"<umi-rom/bootstrap.py>",Py_file_input);
    if(!code){
#ifdef PYUMI_NATIVE_PC_SERVICES
 PyErr_Print();
#endif
 return refuse();
}
    PyObject *module=PyImport_ExecCodeModule("_umi_bank_bootstrap",code);
    Py_DecRef(code);
    if(!module){
#ifdef PYUMI_NATIVE_PC_SERVICES
 PyErr_Print();
#endif
 return refuse();
}
    owned=PyObject_GetAttrString(module,"run_frame");
    Py_DecRef(module);
    if(!owned||!PyCallable_Check(owned)||!umi_arena_check(&arena))return refuse();
    phase=RUNNING;
    return owned;
}
int pyumi_native_stop(void *handler){
    if(phase!=RUNNING||!handler||handler!=owned)return 0;
    Py_DecRef(owned);owned=0;
    int status=Py_FinalizeEx();
    int ok=status==0&&umi_arena_check(&arena);
    phase=ok?STOPPED:FAILED;return ok;
}
void pyumi_native_stats(pyumi_startup_stats*out){
    if(!out)return;
    *out=(pyumi_startup_stats){.capacity=arena.capacity,.peak=arena.peak,.live=arena.used,.failures=arena.failures,.phase=phase,.arena_valid=arena.base?umi_arena_check(&arena):0};
}
