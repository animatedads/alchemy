#include "SysThread.hpp"
#include "SysSemaphore.hpp"
namespace umi {
struct Fixture { SysSemaphore start{true},finish{true}; SysMutex lock{true}; unsigned count=0,err=0; };
class Worker : public SysThread {
    Fixture &f;
public:
    explicit Worker(Fixture &v):f(v) {}
    void start() { createThread(); }
    void dispatch() override {
        f.start.wait();
        if(!f.lock.request() || !f.lock.requestImmediate()) ++f.err;
        yield(); ++f.count;
        if(!f.lock.release() || !f.lock.release()) ++f.err;
        if(!f.finish.wait(1000)) ++f.err;
    }
};
static void *count_once(void *arg) { ++*static_cast<unsigned *>(arg); return nullptr; }
unsigned platform_selftest(Activities &a,void *pool,size_t bytes) {
    Platform p; if(!p.bind(a,pool,bytes)) return 1;
    Fixture f; SysThread root, root2; root.attachThread(); root2.attachThread(); if(!root.equals(root2)) return 2;
    if(f.start.wait(0) || f.lock.release()) return 3;
    Worker one(f),two(f),three(f); one.start();two.start();three.start();
    ActivityId id=99; bool ok=true;
    if(SysThread::createThread(id,ok,bytes,count_once,&f.count)!=11 || id || ok) return 4;
    root.yield(); if(f.count || one.equals(root)) return 5;
    f.start.post(); root.yield(); if(f.lock.requestImmediate()) return 6;
    f.finish.post(); one.waitForTermination();two.waitForTermination();three.waitForTermination();
    if(f.count!=3 || f.err || !f.start.posted()) return 7;
    f.start.reset(); auto t=SysThread::getMillisecondTicks(); if(f.start.wait(1) || SysThread::getMillisecondTicks()<t+1) return 8;
    if(SysThread::longSleep(1000) || SysThread::getMillisecondTicks()<t+2) return 9;
    // Detach while running: no slot reclaimed until worker actually returns.
    for(unsigned i=0;i<20;++i) { if(p.create(id,bytes,count_once,&f.count) || !p.detach(id) || p.join(id)) return 10; root.yield(); }
    if(f.count!=23 || p.create(id,bytes+16,count_once,&f.count)!=22 || id) return 11;
    f.start.close(); f.finish.close(); f.lock.close(); if(!p.unbind()) return 12;
    return 0;
}
}
