/* slam_clr_boot.cpp -- ooRexx starts the .NET runtime inside its own process.
 *  Architecture: Tom Dyer ("think bsf4oorexx style").  Code: Claude (Opus 5.6),
 *  2026-12-24.
 *  oorexx_dotnet_alchemy (ChatGPT) lets .NET host ooRexx and lets ooRexx send
 *  messages to .NET objects. This adds the missing start: ooRexx as the host.
 *  One routine:
 *    clrBoot(hostfxr, runtimeconfig, assembly, type, method, argument)
 *  loads hostfxr, starts the runtime named by runtimeconfig, and calls the
 *  static [UnmanagedCallersOnly] method: ulong method(byte* utf8). Its result
 *  is an object handle for AlchemyDotNetObject. A failure raises a syntax
 *  error that says which step failed. The runtime can be started once a
 *  process; later calls use the one that runs.
 *  The hostfxr entry points are Microsoft's documented hosting interface.
 */
#include <oorexxapi.h>
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <mutex>
#include <string>

typedef void *hostfxr_handle;
typedef int32_t (*init_fn)(const char *, const void *, hostfxr_handle *);
typedef int32_t (*delegate_fn)(hostfxr_handle, int32_t, void **);
typedef int32_t (*close_fn)(hostfxr_handle);
typedef int (*load_fn)(const char *, const char *, const char *, const char *, void *, void **);
typedef uint64_t (*boot_fn)(const char *);

static const int32_t LOAD_ASSEMBLY = 5;                 /* hdt_load_assembly_and_get_function_pointer */
static const char *UNMANAGED = (const char *)-1;        /* UNMANAGEDCALLERSONLY_METHOD */
static std::mutex gate;
static load_fn loader = nullptr;

static RexxObjectPtr fail(RexxCallContext *c, const std::string &step, int32_t rc)
{
    char hex[16];
    snprintf(hex, sizeof hex, "0x%08x", (unsigned)rc);
    c->RaiseException1(40900, c->String((".NET could not be started: " + step + " (" + hex + ")").c_str()));
    return NULLOBJECT;
}

RexxRoutine6(RexxObjectPtr, clrBoot, CSTRING, fxr, CSTRING, config, CSTRING, assembly, CSTRING, type, CSTRING, method, CSTRING, argument)
{
    std::lock_guard<std::mutex> hold(gate);
    if (!loader)
    {
        void *lib = dlopen(fxr, RTLD_LAZY | RTLD_LOCAL);
        if (!lib) return fail(context, std::string("hostfxr not loaded, ") + dlerror(), 0);
        init_fn init = (init_fn)dlsym(lib, "hostfxr_initialize_for_runtime_config");
        delegate_fn get = (delegate_fn)dlsym(lib, "hostfxr_get_runtime_delegate");
        close_fn close = (close_fn)dlsym(lib, "hostfxr_close");
        if (!init || !get || !close) return fail(context, "hostfxr lacks the hosting functions", 0);
        hostfxr_handle h = nullptr;
        int32_t rc = init(config, nullptr, &h);
        if (rc < 0 || rc > 2 || !h) { if (h) close(h); return fail(context, std::string("no runtime fits ") + config, rc); }
        void *f = nullptr;
        rc = get(h, LOAD_ASSEMBLY, &f);
        close(h);
        if (rc != 0 || !f) return fail(context, "the assembly loader was refused", rc);
        loader = (load_fn)f;
    }
    void *entry = nullptr;
    int rc = loader(assembly, type, method, UNMANAGED, nullptr, &entry);
    if (rc != 0 || !entry) return fail(context, std::string("no entry point ") + type + "." + method, rc);
    uint64_t handle = ((boot_fn)entry)(argument);
    if (handle == 0) return fail(context, "the managed side refused to start", 0);
    return context->UnsignedInt64(handle);
}

static RexxRoutineEntry routines[] = {
    REXX_TYPED_ROUTINE(clrBoot, clrBoot),
    REXX_LAST_ROUTINE()
};

RexxPackageEntry SlamClrBoot_package_entry = {
    STANDARD_PACKAGE_HEADER
    REXX_INTERPRETER_5_0_0,
    "SlamClrBoot", "0.1", NULL, NULL, routines, NULL
};
OOREXX_GET_PACKAGE(SlamClrBoot);
