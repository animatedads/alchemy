#include <oorexxapi.h>
#include <cstdio>
#include <cstdint>
__attribute__((noinline)) static void clobberStack() {
    volatile void *junk[4096];
    for (size_t i=0;i<4096;i++) junk[i] = (void*)(uintptr_t)(0x10+8*i);
}
RexxMethod2(RexxObjectPtr, gate_run, CSTRING, name, RexxObjectPtr, extra) {
    RexxThreadContext *t=context->threadContext;
    RexxObjectPtr queue=t->FindClass("REXXQUEUE");
    t->SendMessage2(queue, "OPEN", t->String(name), extra);
    std::printf("immediate CheckCondition=%d\n",(int)t->CheckCondition()); std::fflush(stdout);
    clobberStack();
    RexxRoutineObject gc=t->NewRoutine("gc", "call gc 'F'; return 0", 21);
    t->CallRoutine(gc, NULLOBJECT);
    std::printf("afterGC=SURVIVED\n"); std::fflush(stdout);
    return context->Nil();
}
RexxMethodEntry methods[]={REXX_METHOD(gate_run,gate_run), REXX_LAST_METHOD()};
RexxPackageEntry gate_package_entry={STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,"JDORFX_GATE","0.2.0",NULL,NULL,NULL,methods};
OOREXX_GET_PACKAGE(gate);
