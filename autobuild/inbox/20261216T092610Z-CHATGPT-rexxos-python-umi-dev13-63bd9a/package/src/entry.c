/* Architecture: Tom Dyer. CPython commissioning adapter: ChatGPT. */
#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <stdio.h>
#include "bootstrap.h"
int main(void) {
    PyConfig c; PyConfig_InitIsolatedConfig(&c);
    c.site_import=0; c.user_site_directory=0; c.write_bytecode=0;
    c.install_signal_handlers=0; c.parse_argv=0;
    PyStatus s=PyConfig_SetString(&c,&c.program_name,L"python-umi");
    if(!PyStatus_Exception(s)) s=Py_InitializeFromConfig(&c);
    if(PyStatus_Exception(s)) {fprintf(stderr,"CPython init: %s\n",s.err_msg?s.err_msg:"unknown");PyConfig_Clear(&c);return 22;}
    PyConfig_Clear(&c);
    int rc=PyRun_SimpleString((const char *)bootstrap);
    int fin=Py_FinalizeEx();
    return rc || fin ? 24 : 0;
}
