/* Architecture: Tom Dyer. Hosted frozen-resource commissioning only. */
#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <stdio.h>
#include "bootstrap.h"
#include "frozen.h"
#include "arena.h"
static _Alignas(16) unsigned char heap[32u*1024u*1024u];
static umi_arena arena;
int main(void) {
    if(!umi_arena_init(&arena,heap,sizeof heap)) return 22;
    PyMemAllocatorEx a={.ctx=&arena,.malloc=umi_alloc,.calloc=umi_calloc,.realloc=umi_realloc,.free=umi_free};
    PyMem_SetAllocator(PYMEM_DOMAIN_RAW,&a);
    PyMem_SetAllocator(PYMEM_DOMAIN_MEM,&a);
    PyMem_SetAllocator(PYMEM_DOMAIN_OBJ,&a);
    PyImport_FrozenModules=umi_frozen;
    PyConfig c; PyConfig_InitIsolatedConfig(&c);
    c.site_import=0; c.user_site_directory=0; c.write_bytecode=0;
    c.install_signal_handlers=0; c.parse_argv=0; c.use_frozen_modules=1;
    c.module_search_paths_set=1;
    PyStatus s=PyConfig_SetString(&c,&c.program_name,L"python-umi-frozen");
    if(!PyStatus_Exception(s)) s=PyConfig_SetString(&c,&c.home,L"/umi-rom");
    if(!PyStatus_Exception(s)) s=PyConfig_SetString(&c,&c.filesystem_encoding,L"utf-8");
    if(!PyStatus_Exception(s)) s=PyConfig_SetString(&c,&c.filesystem_errors,L"surrogateescape");
    if(!PyStatus_Exception(s)) s=Py_InitializeFromConfig(&c);
    if(PyStatus_Exception(s)) {fprintf(stderr,"CPython init: %s\n",s.err_msg?s.err_msg:"unknown");PyConfig_Clear(&c);return 22;}
    PyConfig_Clear(&c);
    int rc=PyRun_SimpleString((const char *)bootstrap);
    int fin=Py_FinalizeEx();
    fprintf(stderr,"arena capacity=%zu peak=%zu live=%zu failures=%zu valid=%d\n",arena.capacity,arena.peak,arena.used,arena.failures,umi_arena_check(&arena));
    return rc || fin || !umi_arena_check(&arena) ? 24 : 0;
}
