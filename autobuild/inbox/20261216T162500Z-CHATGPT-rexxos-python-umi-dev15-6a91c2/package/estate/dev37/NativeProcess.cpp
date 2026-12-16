#include "NativeProcess.hpp"
#include <limits.h>
#include <stdlib.h>
#include <time.h>
#include <sys/types.h>
#include <unistd.h>
namespace {
uint64_t state=1;
umi::CpuAccounting source=nullptr;void* context=nullptr;
uint64_t last=0;bool failed=false;
}
namespace umi {
bool bind_cpu_accounting(CpuAccounting fn,void* ctx) noexcept {if(!fn||source)return false;source=fn;context=ctx;return true;}
void reset_native_random() noexcept {state=1;}
}
// Local synthetic process identity; exactly one interpreter process per guest.
extern "C" pid_t getpid() noexcept {return 1;}
// Deterministic legacy C PRNG, not cryptographic randomness. Explicit srand
// repeatability; splitmix64 mixing avoids the all-zero state problem.
extern "C" void srand(unsigned seed) noexcept {state=seed;}
extern "C" int rand() noexcept {
    static_assert(INT_MAX==2147483647,"native 31-bit random profile");
    uint64_t z=(state+=0x9e3779b97f4a7c15ull);
    z=(z^(z>>30))*0xbf58476d1ce4e5b9ull;z=(z^(z>>27))*0x94d049bb133111ebull;
    return int((z^(z>>31))>>33);
}
extern "C" clock_t clock() noexcept {
    static_assert(CLOCKS_PER_SEC==1000000,"native microsecond C clock profile");
    if(!source||failed)return clock_t(-1);
    uint64_t v=0;
    if(!source(context,v)||v<last||v>uint64_t(LONG_MAX)){failed=true;return clock_t(-1);}
    last=v;return clock_t(v);
}
