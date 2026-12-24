#pragma once
#include "activity.h"
namespace umi {
// One cooperative, single-vCPU binding. Caller retains stack pool and clock.
using ThreadRoutine = void *(*)(void *);
class Platform {
    struct Worker { ActivityId id=0; ThreadRoutine fn=nullptr; void *arg=nullptr; bool detached=false,joining=false; } workers_[3];
    Activities *a_=nullptr;
    unsigned char *pool_=nullptr;
    size_t stride_=0;
    static void launch(void *);
    Worker *find(ActivityId);
    void reap();
public:
    bool bind(Activities &,void *,size_t);
    bool unbind();
    Activities &activities();
    int create(ActivityId &,size_t,ThreadRoutine,void *);
    bool detach(ActivityId);
    bool join(ActivityId);
    bool sleep(uint64_t);
    static Platform &current();
};
[[noreturn]] void platform_fault();
unsigned platform_selftest(Activities &,void *,size_t);
unsigned descriptor_selftest(Activities &,void *,size_t);
}
