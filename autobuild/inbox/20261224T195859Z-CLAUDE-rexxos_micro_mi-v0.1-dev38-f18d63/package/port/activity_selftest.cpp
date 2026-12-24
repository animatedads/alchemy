#include "SysActivity.hpp"
#include "SysThread.hpp"
namespace umi {
struct ActivityFixture { SysActivity descriptor; ActivityId seen=0; unsigned errors=0; };
static void *worker(void *arg) {
    auto &f=*static_cast<ActivityFixture *>(arg);
    char local=0;
    auto lo=reinterpret_cast<uintptr_t>(SysActivity::getStackBase());
    auto p=reinterpret_cast<uintptr_t>(&local);
    auto size=SysActivity::getStackSize();
    f.seen=SysActivity::queryThreadID();
    if(!f.descriptor.validateThread() || !f.descriptor.equals(f.seen) || p<lo || p-lo>=size) ++f.errors;
    f.descriptor.close(); // real interpreter closes its descriptor from its own activity
    if(f.descriptor.getThreadID()!=0 || f.descriptor.validateThread()) ++f.errors;
    return nullptr;
}
unsigned descriptor_selftest(Activities &a,void *pool,size_t stride) {
    Platform p; if(!p.bind(a,pool,stride)) return 1;
    SysActivity root; root.useCurrentThread();
    if(!root.validateThread() || !root.equals(a.current())) return 2;
    ActivityId previous=0;
    for(unsigned i=0;i<20;++i) {
        ActivityFixture f;
        if(f.descriptor.start(stride,worker,&f)) return 3;
        auto id=f.descriptor.getThreadID();
        if(!id || id==previous || f.descriptor.validateThread() || f.descriptor.start(stride,worker,&f)!=22) return 4;
        a.yield();
        if(f.errors || f.seen!=id || f.descriptor.getThreadID()) return 5;
        previous=id;
    }
    root.close(); if(root.getThreadID() || root.validateThread() || !p.unbind()) return 6;
    return 0;
}
}
