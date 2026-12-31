// expect UNLOCK_NOT_HELD 12 arc
#import <Foundation/Foundation.h>
#include <pthread.h>
#include <signal.h>
#include <time.h>
#include <unistd.h>
#include <dispatch/dispatch.h>
#include <mach/mach_time.h>
#include <malloc/malloc.h>
#import <objc/runtime.h>
#include <os/lock.h>
int main(void) { os_unfair_lock l = OS_UNFAIR_LOCK_INIT; os_unfair_lock_unlock(&l); return 0; }
