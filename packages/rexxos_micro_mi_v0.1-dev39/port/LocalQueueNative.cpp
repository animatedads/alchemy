// µMI private RexxAPI queue subset, r13938 public and internal declarations.
// Single cooperative vCPU; no I/O, no parent transport, no persistence.
#include "rexx.h"
#include "oorexxapi.h"
#include "RexxInternalApis.h"
#include "MemoryPort.hpp"
#include "activity.h"
#include <stdint.h>
#include <new>
namespace {
constexpr size_t max_queues=32, max_entries=1024, max_item=1024*1024;
struct Item { Item *next; char *bytes; size_t length; };
struct Queue { char name[MAX_QUEUE_NAME_LENGTH+1]; Item *first,*last; size_t count,waiters; bool used; };
Queue queues[max_queues]{};
bool initialized=false;
size_t entries=0;
uint64_t next_name=1;
char upper(char c) { return c>='a'&&c<='z'?char(c-'a'+'A'):c; }
bool equal(const char *a,const char *b) { while(*a&&upper(*a)==upper(*b)){++a;++b;} return upper(*a)==upper(*b); }
size_t length(const char *s) { size_t n=0; while(s[n]) ++n; return n; }
void copy(char *d,const char *s,size_t n) { for(size_t i=0;i<n;++i) d[i]=s[i]; }
bool valid(const char *s) {
    if(!s||!*s) return false;
    for(size_t i=0;s[i];++i) {
        if(i>=MAX_QUEUE_NAME_LENGTH) return false;
        char c=upper(s[i]);
        if(!((c>='A'&&c<='Z')||(c>='0'&&c<='9')||c=='.'||c=='?'||c=='!'||c=='_')) return false;
    }
    return true;
}
bool session(const char *s) { return !s||equal(s,"SESSION"); }
Queue *find(const char *s) {
    if(session(s)) return &queues[0];
    for(size_t i=1;i<max_queues;++i) if(queues[i].used&&equal(s,queues[i].name)) return &queues[i];
    return nullptr;
}
Queue *vacant() { for(size_t i=1;i<max_queues;++i) if(!queues[i].used) return &queues[i]; return nullptr; }
void create(Queue &q,const char *s) { q={}; copy(q.name,s,length(s)+1); q.used=true; }
void release(void *p) { if(!umi::release_memory(p)) __builtin_trap(); }
void clear(Queue &q) { while(q.first) { auto p=q.first; q.first=p->next; release(p->bytes); release(p); --entries; } q.last=nullptr; q.count=0; }
bool waiting(Queue &q) { return q.waiters!=0; }
RexxReturnCode lookup(const char *s,Queue *&q) { if(!initialized) return RXQUEUE_NOTINIT; if(!session(s)&&!valid(s)) return RXQUEUE_BADQNAME; q=find(s); return q?RXQUEUE_OK:RXQUEUE_NOTREG; }
bool generated(char (&name)[21]) {
    // Monotonic, address-independent names. Check against user names as well.
    while(next_name) {
        const char prefix[]="UMIQ"; copy(name,prefix,4); uint64_t n=next_name++;
        for(unsigned i=0;i<16;++i) { name[19-i]="0123456789ABCDEF"[n&15]; n>>=4; }
        name[20]=0;
        if(!find(name)) return true;
    }
    return false;
}
}
RexxReturnCode RexxEntry RexxCreateSessionQueue() {
    if(!initialized) { create(queues[0],"SESSION"); initialized=true; }
    return RXQUEUE_OK;
}
RexxReturnCode RexxEntry RexxDeleteSessionQueue() {
    if(!initialized) return RXQUEUE_OK;
    for(auto &q:queues) if(q.used&&waiting(q)) return RXQUEUE_ACCESS;
    for(auto &q:queues) if(q.used) { clear(q); q={}; }
    initialized=false;
    return RXQUEUE_OK;
}
RexxReturnCode RexxEntry RexxCreateQueue(char *out,size_t size,const char *name,size_t *dup) {
    if(!initialized) return RXQUEUE_NOTINIT;
    if(!out||!dup||!size) return RXQUEUE_STORAGE;
    if(name&&(!valid(name)||session(name))) return RXQUEUE_BADQNAME;
    auto q=vacant(); if(!q) return RXQUEUE_MAXREG;
    bool duplicate=name&&find(name); char buf[21];
    if(!name||duplicate) { if(size<sizeof buf) return RXQUEUE_STORAGE; if(!generated(buf)) return RXQUEUE_MAXREG; }
    const char *chosen=(!name||duplicate)?buf:name;
    size_t n=length(chosen); if(n>=size) return RXQUEUE_STORAGE;
    create(*q,chosen); copy(out,q->name,n+1); *dup=duplicate; return RXQUEUE_OK;
}
RexxReturnCode RexxEntry RexxOpenQueue(const char *name,size_t *dup) {
    if(!initialized) return RXQUEUE_NOTINIT;
    if(!dup) return RXQUEUE_STORAGE;
    if(!name||!valid(name)) return RXQUEUE_BADQNAME;
    if(find(name)) { *dup=1; return RXQUEUE_OK; }
    auto q=vacant(); if(!q) return RXQUEUE_MAXREG;
    create(*q,name); *dup=0; return RXQUEUE_OK;
}
RexxReturnCode RexxEntry RexxQueueExists(const char *name) { Queue *q=nullptr; return lookup(name,q); }
RexxReturnCode RexxEntry RexxDeleteQueue(const char *name) {
    if(!name||session(name)) return RXQUEUE_BADQNAME;
    Queue *q=nullptr; auto rc=lookup(name,q); if(rc) return rc;
    if(waiting(*q)) return RXQUEUE_ACCESS;
    clear(*q); *q={}; return RXQUEUE_OK;
}
RexxReturnCode RexxEntry RexxClearQueue(const char *name) { Queue *q=nullptr; auto rc=lookup(name,q); if(rc) return rc; clear(*q); return RXQUEUE_OK; }
RexxReturnCode RexxEntry RexxQueryQueue(const char *name,size_t *count) { if(!count) return RXQUEUE_STORAGE; Queue *q=nullptr; auto rc=lookup(name,q); if(rc) return rc; *count=q->count; return RXQUEUE_OK; }
RexxReturnCode RexxEntry RexxAddQueue(const char *name,PCONSTRXSTRING data,size_t flag) {
    if(flag!=RXQUEUE_FIFO&&flag!=RXQUEUE_LIFO) return RXQUEUE_PRIORITY;
    if(!data||(!data->strptr&&data->strlength)) return RXQUEUE_STORAGE;
    if(data->strlength>max_item) return RXQUEUE_SIZE;
    Queue *q=nullptr; auto rc=lookup(name,q); if(rc) return rc;
    if(entries==max_entries) return RXQUEUE_NOEMEM;
    auto p=static_cast<Item *>(umi::allocate_result(sizeof(Item))); if(!p) return RXQUEUE_NOEMEM;
    auto b=static_cast<char *>(umi::allocate_result(data->strlength+1)); if(!b) { release(p); return RXQUEUE_NOEMEM; }
    copy(b,data->strptr,data->strlength); b[data->strlength]=0; ::new (p) Item{nullptr,b,data->strlength};
    if(flag==RXQUEUE_LIFO) { p->next=q->first; q->first=p; if(!q->last) q->last=p; }
    else { if(q->last) q->last->next=p; else q->first=p; q->last=p; }
    ++q->count; ++entries;
    if(auto a=umi::Activities::active()) a->wake_all(q);
    return RXQUEUE_OK;
}
RexxReturnCode RexxEntry RexxPullFromQueue(const char *name,RXSTRING *out,RexxQueueTime *timestamp,size_t flag) {
    if(flag!=RXQUEUE_NOWAIT&&flag!=RXQUEUE_WAIT) return RXQUEUE_BADWAITFLAG;
    if(!out) return RXQUEUE_STORAGE;
    // Calendar-time service is not available; do not manufacture timestamps.
    if(timestamp) return RXQUEUE_ACCESS;
    Queue *q=nullptr; auto rc=lookup(name,q); if(rc) return rc;
    while(!q->first) {
        if(flag==RXQUEUE_NOWAIT) return RXQUEUE_EMPTY;
        auto a=umi::Activities::active(); if(!a) return RXQUEUE_ACCESS;
        ++q->waiters; bool woke=a->park(q); --q->waiters; if(!woke) return RXQUEUE_ACCESS;
    }
    auto p=q->first; q->first=p->next; if(!q->first) q->last=nullptr;
    --q->count; --entries;
    if(out->strptr&&p->length<out->strlength) { copy(out->strptr,p->bytes,p->length+1); release(p->bytes); }
    else out->strptr=p->bytes;
    out->strlength=p->length; release(p); return RXQUEUE_OK;
}
void *REXXENTRY RexxAllocateMemory(size_t n) { return umi::allocate_result(n); }
RexxReturnCode REXXENTRY RexxFreeMemory(void *p) { return umi::release_memory(p)?0:RXQUEUE_STORAGE; }
