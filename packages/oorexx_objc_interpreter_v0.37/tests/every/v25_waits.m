#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
#include <pthread.h>
#include <time.h>
#include <errno.h>
static BOOL past(NSDate *a, double s) { double e = -[a timeIntervalSinceNow]; return e >= s && e < s + 0.09; }
int main(void) { @autoreleasepool {
  NSDate *a = [NSDate date]; [NSThread sleepForTimeInterval:0.3]; printf("%d", past(a, 0.3)); a = [NSDate date]; usleep(100000); printf("%d", past(a, 0.1));
  dispatch_semaphore_t s = dispatch_semaphore_create(0); a = [NSDate date]; long r = dispatch_semaphore_wait(s, dispatch_time(DISPATCH_TIME_NOW, 200000000)); printf("%d%d", r != 0, past(a, 0.2));
  dispatch_group_t g = dispatch_group_create(); dispatch_group_enter(g); a = [NSDate date]; r = dispatch_group_wait(g, dispatch_time(DISPATCH_TIME_NOW, 200000000)); printf("%d%d", r != 0, past(a, 0.2)); dispatch_group_leave(g);
  NSCondition *c = [NSCondition new]; [c lock]; a = [NSDate date]; BOOL ok = [c waitUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.2]]; printf("%d%d", ok, past(a, 0.2)); [c unlock];
  NSConditionLock *l = [[NSConditionLock alloc] initWithCondition:0]; a = [NSDate date]; ok = [l lockWhenCondition:5 beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.2]]; printf("%d%d", ok, past(a, 0.2));
  NSLock *k = [NSLock new]; [k lock]; __block BOOL got = YES, t = NO; dispatch_group_async(g, dispatch_get_global_queue(0, 0), ^{ NSDate *b = [NSDate date]; got = [k lockBeforeDate:[NSDate dateWithTimeIntervalSinceNow:0.2]]; t = past(b, 0.2); }); dispatch_group_wait(g, DISPATCH_TIME_FOREVER); [k unlock]; printf("%d%d", got, t);
  pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t v = PTHREAD_COND_INITIALIZER; pthread_mutex_lock(&m); struct timespec e; clock_gettime(CLOCK_REALTIME, &e); e.tv_nsec += 200000000; if (e.tv_nsec > 999999999) { e.tv_sec++; e.tv_nsec -= 1000000000; } a = [NSDate date]; int rc = pthread_cond_timedwait(&v, &m, &e); pthread_mutex_unlock(&m); printf("%d%d", rc == ETIMEDOUT, past(a, 0.19));
  a = [NSDate date]; double up = [NSProcessInfo processInfo].systemUptime; clock_t c0 = clock(); [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.2]]; usleep(200000); printf("%d%d\n", [NSProcessInfo processInfo].systemUptime - up >= 0.2, (clock() - c0) < CLOCKS_PER_SEC / 5);
} return 0; }
