/* Genuine CPython module, built outside the guest core. No dlopen or host ABI. */
#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include "abi.h"
#ifdef ROM2_GRAPH
#include "abi_graph.h"
#endif
#include "counter_dependency.h"
#if PY_VERSION_HEX != 0x030d05f0
#error Requires pinned CPython 3.13.5
#endif
static PyObject *push(PyObject *self,PyObject *arg){
 (void)self;
 unsigned long long n=PyLong_AsUnsignedLongLong(arg);
 if(PyErr_Occurred())return NULL;
 return PyLong_FromUnsignedLongLong(counter_push(n));
}
static PyObject *snapshot(PyObject *self,PyObject *unused){
 (void)self;(void)unused;
 return Py_BuildValue("(KKK)",(unsigned long long)counter_total(),(unsigned long long)counter_count(),(unsigned long long)counter_seed());
}
static PyObject *reset(PyObject *self,PyObject *unused){
 (void)self;(void)unused;counter_reset();
 return PyLong_FromUnsignedLongLong(counter_total());
}
static PyMethodDef methods[]={
 {"push",push,METH_O,"Add one unsigned 64-bit value."},
 {"snapshot",snapshot,METH_NOARGS,"Return (total, count, seed)."},
 {"reset",reset,METH_NOARGS,"Restore generation-private initial state."},
 {NULL,NULL,0,NULL}};
static struct PyModuleDef mod={PyModuleDef_HEAD_INIT,"umi_counter","Externally provisioned native counter.",-1,methods,NULL,NULL,NULL,NULL};
__attribute__((section(".entry"))) PyMODINIT_FUNC PyInit_umi_counter(void){return PyModule_Create(&mod);}
#ifdef ROM2_GRAPH
const struct rom2_graph_header header __attribute__((section(".rom_header"),used))={
 {ROM2_MAGIC,GRAPH_ABI,(uintptr_t)PyInit_umi_counter,ROM2_DATA,
 (uintptr_t)PyModule_Create2,(uintptr_t)PyLong_AsUnsignedLongLong,(uintptr_t)PyLong_FromUnsignedLongLong,(uintptr_t)PyErr_Occurred,(uintptr_t)Py_BuildValue},
 PROVIDER_ABI,PROVIDER_CONST,
 {(uintptr_t)counter_push,(uintptr_t)counter_total,(uintptr_t)counter_count,(uintptr_t)counter_seed,(uintptr_t)counter_reset}
};
#else
const struct rom2_header header __attribute__((section(".rom_header"),used))={
 ROM2_MAGIC,ROM2_ABI,(uintptr_t)PyInit_umi_counter,ROM2_DATA,
 (uintptr_t)PyModule_Create2,(uintptr_t)PyLong_AsUnsignedLongLong,(uintptr_t)PyLong_FromUnsignedLongLong,(uintptr_t)PyErr_Occurred,(uintptr_t)Py_BuildValue
};
#endif
/* A writable image marker; the parent hashes the complete initialized image. */
struct rom2_state_header state_header __attribute__((section(".state_header"),used))={ROM2_STATE_MAGIC,
#ifdef ROM2_GRAPH
 GRAPH_ABI
#else
 ROM2_ABI
#endif
};
