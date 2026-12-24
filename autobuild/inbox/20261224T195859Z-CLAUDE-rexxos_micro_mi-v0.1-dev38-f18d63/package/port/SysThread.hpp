#pragma once
#include "Platform.hpp"
// Proposed native replacement for the r13938 SysThread platform class.
// No pthread ABI: call sites explicitly using pthread_t must be adapted.
class SysThread {
protected:
    bool valid=false,attached=false;
    umi::ActivityId _threadID=0;
    void createThread();
public:
    enum { THREAD_STACK_SIZE=512*1024 };
    SysThread()=default;
    virtual ~SysThread()=default;
    virtual void attachThread();
    virtual void dispatch();
    void terminate();
    void startup() {}
    void shutdown() {}
    void yield();
    bool equals(SysThread &other);
    void waitForTermination();
    static void sleep(int msecs);
    static int longSleep(uint64_t microseconds);
    static uint64_t getMillisecondTicks();
    static int createThread(umi::ActivityId &id,bool &idValid,size_t stackSize,umi::ThreadRoutine,void *);
};
