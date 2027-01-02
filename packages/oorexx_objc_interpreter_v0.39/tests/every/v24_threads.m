#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
#include <pthread.h>
#include <semaphore.h>
@interface Barrier : NSObject - (instancetype)initWithCount:(int)n; - (void)wait; @end
@implementation Barrier { NSCondition *_c; int _n, _here, _round; }
- (instancetype)initWithCount:(int)n { if (self = [super init]) { _n = n; _c = [[NSCondition alloc] init]; } return self; }
- (void)wait { [_c lock]; int r = _round; if (++_here == _n) { _here = 0; _round++; [_c broadcast]; } else while (r == _round) [_c wait]; [_c unlock]; }
@end
static pthread_mutex_t fork_[5]; static int meals[5];
static void *philo(void *a) { int i = (int)(long)a, l = i, r = (i + 1) % 5; if (l > r) { int t = l; l = r; r = t; } for (int k = 0; k < 3; k++) { pthread_mutex_lock(&fork_[l]); sched_yield(); pthread_mutex_lock(&fork_[r]); meals[i]++; pthread_mutex_unlock(&fork_[r]); pthread_mutex_unlock(&fork_[l]); } return NULL; }
int main(void) { @autoreleasepool {
  dispatch_queue_t q = dispatch_get_global_queue(0, 0); dispatch_group_t g = dispatch_group_create();
  Barrier *b = [[Barrier alloc] initWithCount:4]; NSMutableArray *log = [NSMutableArray new]; NSLock *lk = [NSLock new];
  for (int i = 0; i < 4; i++) dispatch_group_async(g, q, ^{ for (int r = 0; r < 3; r++) { [lk lock]; [log addObject:@(r)]; [lk unlock]; [b wait]; } });
  dispatch_group_wait(g, DISPATCH_TIME_FOREVER); printf("%s\n", [log componentsJoinedByString:@""].UTF8String);
  pthread_t t[5]; for (int i = 0; i < 5; i++) pthread_mutex_init(&fork_[i], NULL); for (long i = 0; i < 5; i++) pthread_create(&t[i], NULL, philo, (void *)i); for (int i = 0; i < 5; i++) pthread_join(t[i], NULL);
  printf("%d %d %d %d %d\n", meals[0], meals[1], meals[2], meals[3], meals[4]);
  dispatch_semaphore_t two = dispatch_semaphore_create(2); __block int now = 0, most = 0; for (int i = 0; i < 6; i++) dispatch_group_async(g, q, ^{ dispatch_semaphore_wait(two, DISPATCH_TIME_FOREVER); @synchronized (lk) { now++; most = MAX(most, now); } usleep(1000); @synchronized (lk) { now--; } dispatch_semaphore_signal(two); });
  dispatch_group_wait(g, DISPATCH_TIME_FOREVER); printf("%d %d\n", now, most);
  dispatch_queue_t serial = dispatch_queue_create("s", DISPATCH_QUEUE_SERIAL); dispatch_semaphore_t go = dispatch_semaphore_create(0); __block int order = 0;
  dispatch_async(serial, ^{ dispatch_semaphore_wait(go, DISPATCH_TIME_FOREVER); order = order * 10 + 1; });
  dispatch_group_async(g, q, ^{ dispatch_sync(serial, ^{ order = order * 10 + 2; }); });
  dispatch_group_async(g, q, ^{ usleep(20000); dispatch_semaphore_signal(go); });
  dispatch_group_wait(g, DISPATCH_TIME_FOREVER); printf("%d\n", order);
  NSConditionLock *cl = [[NSConditionLock alloc] initWithCondition:0]; NSMutableString *s = [NSMutableString new];
  for (int w = 0; w < 3; w++) dispatch_group_async(g, q, ^{ for (int k = 0; k < 3; k++) { [cl lockWhenCondition:w]; [s appendFormat:@"%c", 'A' + w]; [cl unlockWithCondition:(w + 1) % 3]; } });
  dispatch_group_wait(g, DISPATCH_TIME_FOREVER); printf("%s\n", s.UTF8String);
  NSOperationQueue *oq = [NSOperationQueue new]; oq.maxConcurrentOperationCount = 2; dispatch_semaphore_t x = dispatch_semaphore_create(0); __block int res = 0;
  [oq addOperationWithBlock:^{ dispatch_semaphore_wait(x, DISPATCH_TIME_FOREVER); res += 1; }]; [oq addOperationWithBlock:^{ res += 10; dispatch_semaphore_signal(x); }]; [oq waitUntilAllOperationsAreFinished]; printf("%d\n", res);
  printf("%ld\n", dispatch_semaphore_wait(x, dispatch_time(DISPATCH_TIME_NOW, 10000000)) != 0 ? 1L : 0L);
} return 0; }
