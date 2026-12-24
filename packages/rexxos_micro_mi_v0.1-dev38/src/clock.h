#pragma once
#include "activity.h"
namespace umi {
// PC/QEMU qualification only, single vCPU: PIT channel 2 calibrates TSC.
// No RTC, interrupt delivery, migration or frequency-change guarantees.
class PcClock {
    uint64_t origin_=0, cycles_per_us_=0;
    static uint64_t read(void *);
    static void idle(void *,uint64_t);
public:
    bool init();
    Clock source() { return cycles_per_us_?Clock{read,idle,this}:Clock{}; }
};
}
