#pragma once
#include "Platform.hpp"
class Activity;
// Native implementation of the r13938 platform descriptor. No pthread ABI.
class SysActivity {
    umi::ActivityId threadId=0;
    bool valid=false, owned=false;
public:
    bool equals(umi::ActivityId t) { return valid && threadId==t; }
    void create(Activity *activity, size_t stackSize); // defined only in real upstream bridge
    void close();
    void useCurrentThread();
    void setPriority(int p);
    bool validateThread();
    umi::ActivityId getThreadID() { return valid?threadId:0; }
    static umi::ActivityId queryThreadID();
    static char *getStackBase();
    static size_t getStackSize();
    // Native transport seam: create a worker without depending on interpreter headers.
    int start(size_t,umi::ThreadRoutine,void *);
};
