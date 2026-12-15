#include "rexx.h"
#include "oorexxapi.h"
#include "RexxInternalApis.h"
#include "MemoryPort.hpp"
#include "activity.h"
#ifdef UMI_NATIVE_PROBE
extern "C" unsigned char stack_bottom[],stack_top[];
#else
#include <cstdio>
#include <pthread.h>
#endif
alignas(16) static unsigned char arena[2*1024*1024], worker_stack[512*1024];
static bool eq(const char *a,const char *b,size_t n) { for(size_t i=0;i<n;++i) if(a[i]!=b[i]) return false; return true; }
#define CHECK(c) do { if(!(c)) return __LINE__; } while(0)
struct Waiter { unsigned rc=999; RXSTRING out{}; };
static void wait(void *p) { auto w=static_cast<Waiter*>(p); w->rc=RexxPullFromQueue("wait",&w->out,nullptr,RXQUEUE_WAIT); }
static unsigned suite(umi::Heap &heap) {
    const size_t baseline=heap.available(); size_t n=999,dup=99; char name[251], second[251];
    CHECK(RexxQueryQueue("SESSION",&n)==RXQUEUE_NOTINIT && n==999);
    CHECK(!RexxCreateSessionQueue()); CHECK(!RexxCreateSessionQueue());
    CHECK(!RexxOpenQueue("session",&dup)&&dup==1);
    CHECK(RexxCreateQueue(name,sizeof name,"SESSION",&dup)==RXQUEUE_BADQNAME);
    CHECK(RexxOpenQueue("invalid name",&dup)==RXQUEUE_BADQNAME);
    CHECK(!RexxCreateQueue(name,sizeof name,"Alpha",&dup)&&!dup&&eq(name,"Alpha",6));
    CHECK(!RexxCreateQueue(second,sizeof second,"ALPHA",&dup)&&dup==1&&!eq(name,second,6));
    CHECK(!RexxOpenQueue("alpha",&dup)&&dup==1);
    CHECK(!RexxQueueExists(second)); CHECK(!RexxDeleteQueue(second));
    CHECK(RexxCreateQueue(second,2,nullptr,&dup)==RXQUEUE_STORAGE);
    CHECK(!RexxCreateQueue(second,sizeof second,nullptr,&dup)&&dup==0);
    CHECK(!RexxDeleteQueue(second));
    char bytes[]={0,'a',char(255),'b'}; CONSTRXSTRING data{sizeof bytes,bytes}, empty{0,nullptr};
    CHECK(!RexxAddQueue("ALPHA",&data,RXQUEUE_FIFO)); bytes[1]='x';
    CHECK(!RexxAddQueue("alpha",&data,RXQUEUE_FIFO)); CHECK(!RexxAddQueue("alpha",&empty,RXQUEUE_LIFO));
    CHECK(!RexxQueryQueue("alpha",&n)&&n==3);
    RXSTRING out{}; CHECK(!RexxPullFromQueue("alpha",&out,nullptr,RXQUEUE_NOWAIT)&&out.strptr&&out.strlength==0); CHECK(!RexxFreeMemory(out.strptr));
    char scratch[8]{}; out={sizeof scratch,scratch};
    CHECK(!RexxPullFromQueue("alpha",&out,nullptr,RXQUEUE_NOWAIT)&&out.strptr==scratch&&out.strlength==4&&scratch[1]=='a'&&scratch[4]==0);
    out={4,scratch}; CHECK(!RexxPullFromQueue("alpha",&out,nullptr,RXQUEUE_NOWAIT)&&out.strptr!=scratch&&out.strlength==4&&out.strptr[1]=='x'); CHECK(!RexxFreeMemory(out.strptr));
    out={}; CHECK(RexxPullFromQueue("alpha",&out,nullptr,RXQUEUE_NOWAIT)==RXQUEUE_EMPTY);
    CHECK(RexxPullFromQueue("alpha",&out,nullptr,RXQUEUE_WAIT)==RXQUEUE_ACCESS);
    CHECK(RexxAddQueue("alpha",&data,9)==RXQUEUE_PRIORITY);
    CHECK(RexxPullFromQueue("alpha",&out,nullptr,9)==RXQUEUE_BADWAITFLAG);
    CHECK(!RexxAddQueue(nullptr,&data,RXQUEUE_FIFO)); RexxQueueTime stamp{};
    CHECK(RexxPullFromQueue("SESSION",&out,&stamp,RXQUEUE_NOWAIT)==RXQUEUE_ACCESS);
    CHECK(!RexxQueryQueue(nullptr,&n)&&n==1); CHECK(!RexxClearQueue("session"));
    CHECK(RexxDeleteQueue("SESSION")==RXQUEUE_BADQNAME);
    auto full=heap.allocate(heap.available()); CHECK(full);
    CHECK(RexxAddQueue("alpha",&data,RXQUEUE_FIFO)==RXQUEUE_NOEMEM); CHECK(heap.release(full));
    CHECK(!RexxQueryQueue("alpha",&n)&&n==0);
    for(unsigned i=0;i<1024;++i) CHECK(!RexxAddQueue("alpha",&empty,RXQUEUE_FIFO));
    CHECK(RexxAddQueue("alpha",&empty,RXQUEUE_FIFO)==RXQUEUE_NOEMEM);
    CHECK(!RexxClearQueue("alpha")); CHECK(!RexxDeleteQueue("alpha"));
    for(unsigned i=0;i<31;++i) CHECK(!RexxCreateQueue(name,sizeof name,nullptr,&dup));
    CHECK(RexxCreateQueue(name,sizeof name,nullptr,&dup)==RXQUEUE_MAXREG);
    CHECK(!RexxDeleteSessionQueue()); CHECK(!RexxDeleteSessionQueue());
    CHECK(heap.valid()&&heap.available()==baseline); return 0;
}
static unsigned cooperative(umi::Heap &heap,umi::Activities &a) {
    auto baseline=heap.available(); CHECK(!RexxCreateSessionQueue()); size_t dup; CHECK(!RexxOpenQueue("wait",&dup));
    Waiter w; auto id=a.spawn(worker_stack,sizeof worker_stack,wait,&w); CHECK(id); CHECK(a.yield());
    CHECK(w.rc==999); CHECK(RexxDeleteQueue("WAIT")==RXQUEUE_ACCESS); CHECK(RexxDeleteSessionQueue()==RXQUEUE_ACCESS);
    CONSTRXSTRING d{4,"test"}; CHECK(!RexxAddQueue("wait",&d,RXQUEUE_FIFO));
    CHECK(RexxDeleteQueue("wait")==RXQUEUE_ACCESS); // woken, but not yet resumed
    CHECK(a.join(id)); CHECK(w.rc==0&&w.out.strlength==4&&eq(w.out.strptr,"test",4)); CHECK(!RexxFreeMemory(w.out.strptr));
    CHECK(!RexxDeleteQueue("wait")); CHECK(!RexxDeleteSessionQueue()); CHECK(heap.valid()&&heap.available()==baseline); return 0;
}
static unsigned run() {
    umi::Heap heap; CHECK(heap.init(arena,sizeof arena)); CHECK(umi::bind_memory(heap));
    for(unsigned i=0;i<100;++i) { auto rc=suite(heap); if(rc) return rc; }
    umi::Activities a;
#ifdef UMI_NATIVE_PROBE
    CHECK(a.init(stack_bottom,reinterpret_cast<uintptr_t>(stack_top)-reinterpret_cast<uintptr_t>(stack_bottom)));
#else
    pthread_attr_t attr; void *base=nullptr; size_t bytes=0;
    CHECK(pthread_getattr_np(pthread_self(),&attr)==0);
    CHECK(pthread_attr_getstack(&attr,&base,&bytes)==0); CHECK(pthread_attr_destroy(&attr)==0);
    CHECK(a.init(base,bytes));
#endif
    for(unsigned i=0;i<1000;++i) { auto rc=cooperative(heap,a); if(rc) return rc; }
    CHECK(a.close()); return 0;
}
#ifdef UMI_NATIVE_PROBE
extern "C" int eh_host_main() { return run(); }
#else
int main() { auto rc=run(); if(rc) { std::printf("FAIL line %u\n",rc); return 1; } std::puts("PASS 100 queue lifecycle/capacity suites, 102400 entries, 1000 cooperative wait/wake suites"); return 0; }
#endif
