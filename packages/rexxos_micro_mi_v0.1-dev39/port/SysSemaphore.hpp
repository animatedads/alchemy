#pragma once
#include "Platform.hpp"
#include "SysThread.hpp" // Upstream SysSemaphore.hpp exposes SysThread to shared consumers.
class SysSemaphore {
    umi::Event event_;
    bool created=false;
    unsigned waiters_=0;
public:
    SysSemaphore()=default;
    explicit SysSemaphore(bool c) { if(c) create(); }
    void create();
    void open() {}
    void close();
    void post();
    void wait();
    bool wait(uint32_t);
    void reset();
    bool posted() { return created && event_.posted(); }
};
class SysMutex {
    umi::Mutex mutex_;
    bool created=false;
    unsigned waiters_=0;
public:
    SysMutex()=default;
    explicit SysMutex(bool c,bool critical=false) { if(c) create(critical); }
    void create(bool critical=false);
    void open() {}
    void close();
    bool request(uint32_t);
    bool request();
    bool release();
    bool requestImmediate();
};
