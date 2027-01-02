// expect TIMEBASE 11 arc
#import <Foundation/Foundation.h>
#include <pthread.h>
#include <signal.h>
#include <time.h>
#include <unistd.h>
#include <dispatch/dispatch.h>
#include <mach/mach_time.h>
#include <malloc/malloc.h>
#import <objc/runtime.h>
int main(void) { mach_timebase_info_data_t t; mach_timebase_info(&t); printf("%d\n", t.denom > 0); return 0; }
