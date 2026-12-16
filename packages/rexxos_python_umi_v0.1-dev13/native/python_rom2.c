/* Architecture Tom Dyer. Fixed-profile offline native extension admission.
 * Integrity is the provisioning parent's job; this is not a hostile-code sandbox. */
#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include "rom2/abi.h"
extern uint64_t pd4[];
static int installed;
int pyumi_rom2_init(void){
 const volatile struct rom2_header *h=(const volatile struct rom2_header *)(uintptr_t)ROM2_CONST;
 const volatile struct rom2_state_header *s=(const volatile struct rom2_state_header *)(uintptr_t)ROM2_DATA;
 if(installed || h->magic!=ROM2_MAGIC || h->abi!=ROM2_ABI ||
    h->entry!=ROM2_TEXT || h->data!=ROM2_DATA ||
    h->module_create!=(uintptr_t)PyModule_Create2 ||
    h->as_ulong!=(uintptr_t)PyLong_AsUnsignedLongLong ||
    h->from_ulong!=(uintptr_t)PyLong_FromUnsignedLongLong ||
    h->err_occurred!=(uintptr_t)PyErr_Occurred ||
    h->build_value!=(uintptr_t)Py_BuildValue ||
    s->magic!=ROM2_STATE_MAGIC || s->abi!=ROM2_ABI)return 0;
 /* Boot has already made code R/NX and data RW/NX. Enable only admitted
  * text's 2 MiB page. Constants and private state remain non-executable. */
 if((pd4[16]&0x8000000000000083ULL)!=0x8000000000000081ULL ||
    (pd4[17]&0x8000000000000083ULL)!=0x8000000000000081ULL ||
    (pd4[24]&0x8000000000000083ULL)!=0x8000000000000083ULL)return 0;
 pd4[16]&=~(UINT64_C(1)<<63);
 uintptr_t cr3; __asm__ volatile("mov %%cr3,%0":"=r"(cr3)); __asm__ volatile("mov %0,%%cr3"::"r"(cr3):"memory");
 installed=1;
 return PyImport_AppendInittab("umi_counter",(PyObject *(*)(void))(uintptr_t)ROM2_TEXT)==0;
}
