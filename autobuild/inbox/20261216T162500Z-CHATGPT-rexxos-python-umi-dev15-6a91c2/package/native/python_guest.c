/* Architecture Tom Dyer. One-job BIOS3 guest entry for real CPython.
 * The startup implementation is supplied by the full native CPython port,
 * never by a mock. Compile this object independently; do not claim boot
 * until the final image links and actual source passes the common parent. */
#include <stdint.h>
#include "python_bank.h"
#ifdef PYUMI_GUEST_TIMER
#include "guest_timer.h"
#endif
static void wait_bank(void){
#ifdef PYUMI_GUEST_TIMER
    pyumi_timer_wait();
#else
    __asm__ volatile("pause");
#endif
}
static pyumi_bank bank;
/* Start isolated CPython with native allocator/frozen modules, return a
 * retained callable for bootstrap.run_frame; NULL on startup failure.
 * Stop must decref callable, finalize and check the native allocation arena. */
extern void *pyumi_native_start(void);
extern int pyumi_native_stop(void *handler);
static void marker(unsigned char c){__asm__ volatile("outb %0,$0xe9"::"a"(c));}
__attribute__((noreturn)) static void finish(uint32_t rc){
    __asm__ volatile("outl %0,$0xf4"::"a"(rc):"memory");
    for(;;)__asm__ volatile("cli; hlt");
}
void guest_main(uint32_t magic){
    if(magic!=0x2badb002)finish(17);
    marker('P');
#ifdef PYUMI_GUEST_TIMER
    pyumi_timer_init();
    pyumi_timer_delay(2); /* delivery witness before interpreter boot */
    marker('T');
#endif
    void *handler=pyumi_native_start();
    if(!handler)finish(24);
    marker('Y');
    if(pyumi_bank_ready(&bank,(const void*)UINT64_C(0x100000000),(void*)UINT64_C(0x101000000),PYUMI_BANK_SIZE)!=1)finish(17);
    int rc;
    while(!(rc=pyumi_bank_execute(&bank,handler)))wait_bank();
    if(rc<0)finish(17);
    while(!(rc=pyumi_bank_ack(&bank)))wait_bank();
    if(rc<0)finish(17);
    if(!pyumi_native_stop(handler))finish(24);
    finish(16);
}
