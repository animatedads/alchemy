/* Architecture Tom Dyer. Fixed-profile offline native extension admission.
 * Integrity is the provisioning parent's job; this is not a hostile-code sandbox. */
#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include "rom2/abi.h"
#ifdef PYUMI_ROM2_GRAPH
#include "rom2/abi_graph.h"
#define EXPECTED_ABI GRAPH_ABI
#else
#define EXPECTED_ABI ROM2_ABI
#endif
extern uint64_t pd4[];
static int installed;
int pyumi_rom2_init(void){
 const volatile struct rom2_header *h=(const volatile struct rom2_header *)(uintptr_t)ROM2_CONST;
 const volatile struct rom2_state_header *s=(const volatile struct rom2_state_header *)(uintptr_t)ROM2_DATA;
 if(installed || h->magic!=ROM2_MAGIC || h->abi!=EXPECTED_ABI ||
    h->entry!=ROM2_TEXT || h->data!=ROM2_DATA ||
    h->module_create!=(uintptr_t)PyModule_Create2 ||
    h->as_ulong!=(uintptr_t)PyLong_AsUnsignedLongLong ||
    h->from_ulong!=(uintptr_t)PyLong_FromUnsignedLongLong ||
    h->err_occurred!=(uintptr_t)PyErr_Occurred ||
    h->build_value!=(uintptr_t)Py_BuildValue ||
    s->magic!=ROM2_STATE_MAGIC || s->abi!=EXPECTED_ABI)return 0;
 /* Boot has already made code R/NX and data RW/NX. Enable only admitted
  * text's 2 MiB page. Constants and private state remain non-executable. */
 if((pd4[16]&0x8000000000000083ULL)!=0x8000000000000081ULL ||
    (pd4[17]&0x8000000000000083ULL)!=0x8000000000000081ULL ||
    (pd4[24]&0x8000000000000083ULL)!=0x8000000000000083ULL)return 0;
#ifdef PYUMI_ROM2_GRAPH
 const volatile struct rom2_graph_header *g=(const volatile struct rom2_graph_header *)(uintptr_t)ROM2_CONST;
 const volatile struct provider_header *p=(const volatile struct provider_header *)(uintptr_t)PROVIDER_CONST;
 const volatile struct rom2_state_header *ps=(const volatile struct rom2_state_header *)(uintptr_t)PROVIDER_DATA;
 if(g->provider_abi!=PROVIDER_ABI || g->provider_header!=PROVIDER_CONST ||
    p->magic!=PROVIDER_MAGIC || p->abi!=PROVIDER_ABI || p->data!=PROVIDER_DATA ||
    ps->magic!=PROVIDER_STATE_MAGIC || ps->abi!=PROVIDER_ABI)return 0;
 const uint64_t ex[]={p->exports.push,p->exports.total,p->exports.count,p->exports.seed,p->exports.reset};
 const uint64_t im[]={g->imports.push,g->imports.total,g->imports.count,g->imports.seed,g->imports.reset};
 for(unsigned i=0;i<5;++i){
  if(ex[i]!=im[i] || ex[i]<PROVIDER_TEXT || ex[i]>=PROVIDER_TEXT+ROM2_CAP)return 0;
  for(unsigned j=0;j<i;++j)if(ex[i]==ex[j])return 0;
 }
 if(ex[0]!=PROVIDER_TEXT ||
    (pd4[18]&0x8000000000000083ULL)!=0x8000000000000081ULL ||
    (pd4[19]&0x8000000000000083ULL)!=0x8000000000000081ULL ||
    (pd4[25]&0x8000000000000083ULL)!=0x8000000000000083ULL)return 0;
 /* Admission is all-or-nothing; neither module executes until both pass. */
 pd4[18]&=~(UINT64_C(1)<<63);
#endif
 pd4[16]&=~(UINT64_C(1)<<63);
 uintptr_t cr3; __asm__ volatile("mov %%cr3,%0":"=r"(cr3)); __asm__ volatile("mov %0,%%cr3"::"r"(cr3):"memory");
 installed=1;
 return PyImport_AppendInittab("umi_counter",(PyObject *(*)(void))(uintptr_t)ROM2_TEXT)==0;
}
