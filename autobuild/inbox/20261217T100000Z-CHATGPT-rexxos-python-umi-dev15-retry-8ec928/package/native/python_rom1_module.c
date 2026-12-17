/* Architecture Tom Dyer. Typed CPython entry points; no dynamic FFI. */
#define PY_SSIZE_T_CLEAN
#include <Python.h>
extern unsigned long pyumi_rom1_sum(unsigned long,unsigned long);
extern unsigned long pyumi_rom1_product(unsigned long,unsigned long);
extern unsigned long pyumi_rom1_accumulate(unsigned long*,unsigned long);
typedef unsigned long (*binary_fn)(unsigned long,unsigned long);
static int integer(PyObject *obj,unsigned long *v){*v=PyLong_AsUnsignedLong(obj);return !PyErr_Occurred();}
static PyObject *binary(PyObject *args,binary_fn fn){
 PyObject *a,*b;unsigned long x,y;
 if(!PyArg_ParseTuple(args,"OO",&a,&b)||!integer(a,&x)||!integer(b,&y))return NULL;
 return PyLong_FromUnsignedLong(fn(x,y));
}
static PyObject *sum(PyObject*self,PyObject *a){(void)self;return binary(a,pyumi_rom1_sum);}
static PyObject *product(PyObject*self,PyObject *a){(void)self;return binary(a,pyumi_rom1_product);}
static PyObject *accumulate(PyObject*self,PyObject *args){
 (void)self;PyObject *a,*b;unsigned long state,x;
 if(!PyArg_ParseTuple(args,"OO",&a,&b)||!integer(a,&state))return NULL;
 PyObject *it=PyObject_GetIter(b);if(!it)return NULL;
 PyObject *item;unsigned count=0;
 while((item=PyIter_Next(it))){
  int ok=integer(item,&x);Py_DECREF(item);
  if(!ok){Py_DECREF(it);return NULL;}
  if(++count>65536){Py_DECREF(it);PyErr_SetString(PyExc_ValueError,"ROM1 sequence budget exceeded");return NULL;}
  if(pyumi_rom1_accumulate(&state,x)!=state){Py_DECREF(it);PyErr_SetString(PyExc_RuntimeError,"ROM1 inconsistent result");return NULL;}
 }
 Py_DECREF(it);if(PyErr_Occurred())return NULL;
 return PyLong_FromUnsignedLong(state);
}
static PyObject *catalogue(PyObject*self,PyObject*unused){(void)self;(void)unused;return Py_BuildValue("(ss)","elf/math-a.so","elf/math-b.so");}
static PyMethodDef methods[]={
 {"sum",sum,METH_VARARGS,"Unsigned 64-bit modular addition."},
 {"product",product,METH_VARARGS,"Unsigned 64-bit modular multiplication."},
 {"accumulate",accumulate,METH_VARARGS,"Accumulate using caller-owned native state."},
 {"catalogue",catalogue,METH_NOARGS,"Admitted generation library identities."},
 {NULL,NULL,0,NULL}};
static PyModuleDef module={PyModuleDef_HEAD_INIT,"_umi_rom1","Typed ROM1 commissioning binding.",-1,methods,NULL,NULL,NULL,NULL};
static PyObject *init_module(void){return PyModule_Create(&module);}
int pyumi_rom1_register(void){return PyImport_AppendInittab("_umi_rom1",init_module)==0;}
