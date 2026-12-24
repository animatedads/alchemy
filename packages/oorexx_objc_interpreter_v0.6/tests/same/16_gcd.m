#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface Box : NSObject { dispatch_queue_t _q; }
@property (nonatomic) int n;

- (void)add:(int)k; - (int)total;
@end
@implementation Box
- (id)init { if ((self = [super init])) _q = dispatch_queue_create("box", DISPATCH_QUEUE_SERIAL); return self; }
- (void)add:(int)k { dispatch_async(_q, ^{ self->_n += k; }); }
- (int)total { __block int t; dispatch_sync(_q, ^{ t = self->_n; }); return t; }
- (void)dealloc { printf("box gone\n"); }
@end
int main() { @autoreleasepool {
  dispatch_queue_t s = dispatch_queue_create("s", DISPATCH_QUEUE_SERIAL), g = dispatch_get_global_queue(0, 0);
  __block int x = 0;
  for (int i = 1; i <= 4; i++) dispatch_async(s, ^{ x = x * 10 + i; });
  dispatch_sync(s, ^{ x = x * 10 + 9; }); printf("%d\n", x);
  dispatch_group_t gr = dispatch_group_create(); __block int a = 0, b = 0;
  dispatch_group_async(gr, g, ^{ a = 1; }); dispatch_group_enter(gr); dispatch_async(g, ^{ b = 2; dispatch_group_leave(gr); });
  printf("%ld ", dispatch_group_wait(gr, DISPATCH_TIME_FOREVER)); printf("%d\n", a + b);
  dispatch_semaphore_t sem = dispatch_semaphore_create(0); __block NSString *got = nil;
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 20 * NSEC_PER_MSEC), g, ^{ got = @"late"; dispatch_semaphore_signal(sem); });
  dispatch_semaphore_wait(sem, DISPATCH_TIME_FOREVER); printf("%s\n", [got UTF8String]);
  printf("%d\n", dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_MSEC)) != 0);
  { Box *bx = [Box new]; for (int i = 1; i <= 10; i++) [bx add:i]; printf("%d\n", [bx total]); }
  __block int parts[4] = {0}; int *pp = parts; dispatch_apply(4, g, ^(size_t i) { pp[i] = (int)i * 2; }); printf("%d %d\n", parts[1], parts[3]);
  dispatch_queue_t c = dispatch_queue_create("c", DISPATCH_QUEUE_CONCURRENT); __block int w = 0; __block int r1 = 0, r2 = 0;
  dispatch_barrier_async(c, ^{ w = 5; }); dispatch_async(c, ^{ r1 = w; }); dispatch_async(c, ^{ r2 = w; }); dispatch_barrier_sync(c, ^{ w = 6; }); printf("%d %d %d\n", r1, r2, w);
  dispatch_semaphore_t done = dispatch_semaphore_create(0); __block int m = 0; NSLock *lock = [NSLock new];
  for (int i = 0; i < 3; i++) dispatch_async(g, ^{ [lock lock]; m += 1; [lock unlock]; dispatch_semaphore_signal(done); }); for (int i = 0; i < 3; i++) dispatch_semaphore_wait(done, DISPATCH_TIME_FOREVER); printf("%d\n", m);
  __block int left = 1; dispatch_group_notify(gr, s, ^{ left = 0; }); dispatch_sync(s, ^{}); printf("%d\n", left);
  printf("%s\n", dispatch_queue_get_label(s));
} return 0; }
