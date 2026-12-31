// expect THREAD_LEFT 0 arc
#import <Foundation/Foundation.h>
#include <pthread.h>
#include <signal.h>
#include <time.h>
#include <unistd.h>
#include <dispatch/dispatch.h>
#include <mach/mach_time.h>
#include <malloc/malloc.h>
#import <objc/runtime.h>
int main(void) { dispatch_semaphore_t s = dispatch_semaphore_create(0); dispatch_async(dispatch_get_global_queue(0, 0), ^{ dispatch_semaphore_wait(s, DISPATCH_TIME_FOREVER); }); usleep(5); return 0; }
