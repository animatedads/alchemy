#include "SysActivity.hpp"
using umi::Platform;
int SysActivity::start(size_t size,umi::ThreadRoutine fn,void *arg) {
    if(valid) return 22;
    auto rc=Platform::current().create(threadId,size,fn,arg);
    valid=owned=rc==0;
    return rc;
}
void SysActivity::close() {
    if(valid && owned && !Platform::current().detach(threadId)) umi::platform_fault();
    threadId=0; valid=owned=false;
}
void SysActivity::useCurrentThread() {
    if(valid && owned) umi::platform_fault();
    threadId=queryThreadID(); valid=true; owned=false;
}
void SysActivity::setPriority(int) { /* single priority, cooperative scheduler */ }
bool SysActivity::validateThread() { return equals(queryThreadID()); }
umi::ActivityId SysActivity::queryThreadID() { return Platform::current().activities().current(); }
char *SysActivity::getStackBase() {
    uintptr_t low=0; size_t size=0;
    if(!Platform::current().activities().bounds(low,size)) umi::platform_fault();
    return reinterpret_cast<char *>(low);
}
size_t SysActivity::getStackSize() {
    uintptr_t low=0; size_t size=0;
    if(!Platform::current().activities().bounds(low,size)) umi::platform_fault();
    return size;
}
