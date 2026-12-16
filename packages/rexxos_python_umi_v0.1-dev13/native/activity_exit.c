/* Architecture Tom Dyer. Native guest retirement. Interpreter-level exit
 * must not publish a successful parent completion or bypass bank ACK. */
#define _GNU_SOURCE
#include <stdlib.h>
#include <unistd.h>
#include <stdint.h>
#include <errno.h>
#include <sys/syscall.h>
_Noreturn void _exit(int status){
 (void)status;__asm__ volatile("outb %0,$0xe9"::"a"((unsigned char)'X'));
 __asm__ volatile("outl %0,$0xf4"::"a"(UINT32_C(24)):"memory");
 for(;;)__asm__ volatile("cli; hlt");
}
_Noreturn void exit(int status){_exit(status);}
_Noreturn void abort(void){_exit(24);}
long syscall(long number,...){
 /* CPython asks its thread identity via this ABI. No host syscall execution. */
 if(number==SYS_gettid)return 1;
 errno=ENOSYS;return -1;
}
