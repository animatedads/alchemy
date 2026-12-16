/* HOST WITNESS ONLY. Exact upstream 3.13.5 public configuration layouts,
 * not a replacement for Python.h in the native source build. Build preflight
 * verifies LP64, GIL-enabled, non-debug/non-stats CPython and shared library.
 * No other CPython object layout is used. Definitions below are from the
 * exact upstream v3.13.5 headers named in third_party/.../GIT-BLOBS.txt. */
#ifndef PYUMI_HOST_3135_ABI_H
#define PYUMI_HOST_3135_ABI_H
#include <stddef.h>
#include <stdint.h>
#include <wchar.h>
#define PyAPI_FUNC(T) extern T
#define PyAPI_DATA(T) extern T
typedef ptrdiff_t Py_ssize_t;
typedef struct _object PyObject;
#define PyMODINIT_FUNC extern PyObject *
#include "Include/patchlevel.h"
#include "Include/cpython/initconfig.h"
#define Py_CPYTHON_PYMEM_H
#include "Include/cpython/pymem.h"
#undef Py_CPYTHON_PYMEM_H
#define Py_CPYTHON_IMPORT_H
#include "Include/cpython/import.h"
#undef Py_CPYTHON_IMPORT_H
/* Exact public function signatures checked against upstream
 * Include/{pylifecycle,pythonrun,import,object,pyerrors}.h and
 * Include/cpython/pylifecycle.h, v3.13.5. No private object structs. */
PyAPI_FUNC(PyStatus) Py_PreInitialize(const PyPreConfig *);
PyAPI_FUNC(PyStatus) Py_InitializeFromConfig(const PyConfig *);
PyAPI_FUNC(int) Py_IsInitialized(void);
PyAPI_FUNC(int) Py_FinalizeEx(void);
PyAPI_FUNC(const char *) Py_GetVersion(void);
PyAPI_FUNC(PyObject *) Py_CompileString(const char *,const char *,int);
PyAPI_FUNC(PyObject *) PyImport_ExecCodeModule(const char *,PyObject *);
PyAPI_FUNC(PyObject *) PyObject_GetAttrString(PyObject *,const char *);
PyAPI_FUNC(int) PyCallable_Check(PyObject *);
PyAPI_FUNC(void) Py_DecRef(PyObject *);
PyAPI_FUNC(void) PyErr_Clear(void);
#define Py_file_input 257
_Static_assert(sizeof(void*)==8&&sizeof(Py_ssize_t)==8&&sizeof(long)==8&&sizeof(wchar_t)==4,
               "3.13.5 LP64 host witness only");
#endif
