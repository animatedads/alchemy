#ifndef PYUMI_GUEST_TIMER_H
#define PYUMI_GUEST_TIMER_H
#include <stdint.h>
/* BIOS3 one-vCPU timer, PIC IRQ0/PIT ch0; IF remains clear outside wait.
 * Guest deadlines/calibration policy remain independent of the tick count. */
void pyumi_timer_init(void);
void pyumi_timer_wait(void);
void pyumi_timer_delay(unsigned ticks);
uint64_t pyumi_timer_ticks(void);
#endif
