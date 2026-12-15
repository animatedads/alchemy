#include "Platform.hpp"
#include "SysThread.hpp"
#include "SysSemaphore.hpp"
namespace umi {
static Platform *active=nullptr;
[[noreturn]] void platform_fault() { __builtin_trap(); }
Platform &Platform::current() { if(!active) platform_fault(); return *active; }
Activities &Platform::activities() { if(active!=this || !a_) platform_fault(); return *a_; }
bool Platform::bind(Activities &a,void *pool,size_t stride) {
    auto p=reinterpret_cast<uintptr_t>(pool);
    if(active || a_ || !p || (p&15) || (stride&15) || stride<4096 || stride>(UINTPTR_MAX-p)/3 || a.current()!=1 || !a.has_clock()) return false;
    pool_=static_cast<unsigned char *>(pool); stride_=stride; a_=&a; active=this; return true;
}
Platform::Worker *Platform::find(ActivityId id) { if(!id) return nullptr; for(auto &w:workers_) if(w.id==id) return &w; return nullptr; }
void Platform::reap() { for(auto &w:workers_) if(w.id && w.detached && a_->finished(w.id)) { if(!a_->join(w.id)) platform_fault(); w=Worker{}; } }
bool Platform::unbind() { if(active!=this || a_->current()!=1) return false; reap(); for(auto &w:workers_) if(w.id) return false; active=nullptr; a_=nullptr; pool_=nullptr; stride_=0; return true; }
void Platform::launch(void *arg) { auto &w=*static_cast<Worker *>(arg); (void)w.fn(w.arg); }
int Platform::create(ActivityId &id,size_t bytes,ThreadRoutine fn,void *arg) {
    id=0; if(active!=this || !fn || bytes<4096 || bytes>stride_ || (bytes&15)) return 22;
    reap(); for(unsigned i=0;i<3;++i) { auto &w=workers_[i]; if(w.id) continue; w.fn=fn; w.arg=arg; w.id=a_->spawn(pool_+i*stride_,bytes,launch,&w); if(!w.id) { w=Worker{}; return 11; } id=w.id; return 0; } return 11;
}
bool Platform::detach(ActivityId id) { if(active!=this) return false; auto w=find(id); if(!w || w->detached || w->joining) return false; w->detached=true; reap(); return true; }
bool Platform::join(ActivityId id) { if(active!=this) return false; auto w=find(id); if(!w || w->detached || w->joining) return false; w->joining=true; if(!a_->join(id)) { w->joining=false; return false; } *w=Worker{}; return true; }
bool Platform::sleep(uint64_t us) { auto &a=activities(); if(!us) { a.yield(); return true; } char key; return a.park_until(&key,a.deadline_after(us))==Wait::timeout; }
}
using umi::Platform;
static void *dispatch_thread(void *arg) { static_cast<SysThread*>(arg)->dispatch(); return nullptr; }
void SysThread::attachThread() { _threadID=Platform::current().activities().current(); attached=valid=true; }
void SysThread::dispatch() {}
void SysThread::createThread() { attached=false; if(createThread(_threadID,valid,THREAD_STACK_SIZE,dispatch_thread,this)) umi::platform_fault(); }
int SysThread::createThread(umi::ActivityId &id,bool &ok,size_t size,umi::ThreadRoutine fn,void *arg) { auto rc=Platform::current().create(id,size,fn,arg); ok=(rc==0); return rc; }
void SysThread::terminate() { if(!attached && valid) { if(!Platform::current().detach(_threadID)) umi::platform_fault(); valid=false; } }
void SysThread::waitForTermination() { if(!attached && valid) { if(!Platform::current().join(_threadID)) umi::platform_fault(); valid=false; } }
void SysThread::yield() { Platform::current().activities().yield(); }
bool SysThread::equals(SysThread &o) { return valid && o.valid && _threadID==o._threadID; }
void SysThread::sleep(int ms) { if(ms<0 || longSleep(uint64_t(ms)*1000)) umi::platform_fault(); }
int SysThread::longSleep(uint64_t us) { return Platform::current().sleep(us)?0:22; }
uint64_t SysThread::getMillisecondTicks() { return Platform::current().activities().deadline_after(0)/1000; }
static umi::Activities &activities() { return Platform::current().activities(); }
void SysSemaphore::create() { if(!created) { event_.reset(); created=true; } }
void SysSemaphore::close() { if(created) { if(waiters_ || activities().has_waiters(&event_)) umi::platform_fault(); event_.reset(); created=false; } }
void SysSemaphore::post() { if(!created) umi::platform_fault(); event_.post(activities()); }
void SysSemaphore::wait() { if(!created) umi::platform_fault(); ++waiters_; auto ok=event_.wait(activities()); --waiters_; if(!ok) umi::platform_fault(); }
bool SysSemaphore::wait(uint32_t ms) { if(!created) return false; ++waiters_; auto r=event_.wait_for(activities(),uint64_t(ms)*1000); --waiters_; if(r==umi::Wait::blocked) umi::platform_fault(); return r==umi::Wait::signaled; }
void SysSemaphore::reset() { if(!created) umi::platform_fault(); event_.reset(); }
void SysMutex::create(bool) { if(!created) { mutex_=umi::Mutex{}; created=true; } }
void SysMutex::close() { if(created) { if(waiters_ || mutex_.held() || activities().has_waiters(&mutex_)) umi::platform_fault(); created=false; } }
bool SysMutex::request(uint32_t ms) { if(!created) return false; ++waiters_; auto r=mutex_.lock_for(activities(),uint64_t(ms)*1000); --waiters_; if(r==umi::Wait::blocked) umi::platform_fault(); return r==umi::Wait::signaled; }
bool SysMutex::request() { if(!created) return false; ++waiters_; auto ok=mutex_.lock(activities()); --waiters_; if(!ok) umi::platform_fault(); return true; }
bool SysMutex::release() { return created && mutex_.unlock(activities()); }
bool SysMutex::requestImmediate() { return created && mutex_.try_lock(activities()); }
