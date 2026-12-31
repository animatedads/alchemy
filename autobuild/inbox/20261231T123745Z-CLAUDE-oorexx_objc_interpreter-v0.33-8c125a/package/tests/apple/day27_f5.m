// -fno-objc-arc  functions instead of blocks, and work on the main thread: nothing may be left
#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
#include <unistd.h>
static int n; static void f(void *c) { n += (int)(long)c; } static void g(void *c, size_t i) { n += (int)i; }
@interface T : NSObject @end @implementation T - (void)dealloc { printf("~T "); [super dealloc]; } - (void)say:(id)x { printf("say "); } - (void)go:(id)x { NSAutoreleasePool *p = [NSAutoreleasePool new]; [self performSelectorOnMainThread:@selector(say:) withObject:x waitUntilDone:YES]; [self performSelectorOnMainThread:@selector(say:) withObject:x waitUntilDone:NO]; [self performSelector:@selector(say:) onThread:[NSThread mainThread] withObject:x waitUntilDone:YES]; [p release]; } @end
int main(void) { NSAutoreleasePool *pool = [NSAutoreleasePool new]; dispatch_queue_t q = dispatch_queue_create("q", NULL); dispatch_group_t gr = dispatch_group_create(); void *one = (void *)1;
 dispatch_sync_f(q, one, f); dispatch_async_f(q, one, f); dispatch_barrier_async_f(q, one, f); dispatch_barrier_sync_f(q, one, f); dispatch_group_async_f(gr, q, one, f); dispatch_group_notify_f(gr, q, one, f); dispatch_group_wait(gr, DISPATCH_TIME_FOREVER); dispatch_apply_f(4, q, NULL, g); dispatch_after_f(dispatch_time(DISPATCH_TIME_NOW, 1000), q, one, f); usleep(20000); dispatch_sync(q, ^{}); printf("%d\n", n); dispatch_release(gr); dispatch_release(q);
 T *t = [T new]; [t performSelectorOnMainThread:@selector(say:) withObject:nil waitUntilDone:YES]; [NSThread detachNewThreadSelector:@selector(go:) toTarget:t withObject:@"x"]; [t release]; [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.1]]; printf(".\n"); [pool drain]; return 0; }
