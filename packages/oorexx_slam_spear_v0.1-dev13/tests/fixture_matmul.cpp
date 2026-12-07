// CPU-only fixture for numerical checks, never linked into production SPEAR.
#include <oorexxapi.h>
#include <vector>
#include <cmath>
RexxRoutine5(RexxObjectPtr, FixtureMatmul, RexxArrayObject, a, RexxArrayObject, b, size_t, m, size_t, k, size_t, n) {
    if (!m || !k || !n || m>65536 || k>32 || n>65536 || m*k>65536 || k*n>65536 || m*n>65536 ||
        context->ArraySize(a)!=m*k || context->ArraySize(b)!=k*n) {
        context->RaiseException1(Rexx_Error_Invalid_argument_user_defined, context->NewStringFromAsciiz("Invalid fixture dimensions"));
        return NULLOBJECT;
    }
    std::vector<float> aa(m*k),bb(k*n);
    double x;
    for(size_t i=0;i<aa.size();++i){
        if(!context->ObjectToDouble(context->ArrayAt(a,i+1),&x)||!std::isfinite(x)) return NULLOBJECT;
        aa[i]=float(x);
    }
    for(size_t i=0;i<bb.size();++i){
        if(!context->ObjectToDouble(context->ArrayAt(b,i+1),&x)||!std::isfinite(x)) return NULLOBJECT;
        bb[i]=float(x);
    }
    auto out=context->NewArray(m*n);
    for(size_t i=0;i<m;++i) for(size_t j=0;j<n;++j){
        float v=0;
        for(size_t l=0;l<k;++l) v+=aa[i*k+l]*bb[l*n+j];
        context->ArrayPut(out,context->DoubleToObject(v),i*n+j+1);
    }
    return out;
}
RexxRoutineEntry fixture_routines[]={REXX_TYPED_ROUTINE(FixtureMatmul,FixtureMatmul),REXX_LAST_ROUTINE()};
RexxPackageEntry fixturematmul_package_entry={STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,"fixturematmul","1.0",NULL,NULL,fixture_routines,NULL};
OOREXX_GET_PACKAGE(fixturematmul)
