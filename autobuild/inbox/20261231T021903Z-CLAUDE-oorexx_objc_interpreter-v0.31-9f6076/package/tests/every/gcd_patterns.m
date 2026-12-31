#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
@interface Debouncer : NSObject { dispatch_queue_t _q; dispatch_block_t _pending; } @property (copy) void (^action)(NSString *); - (instancetype)initWithQueue:(dispatch_queue_t)q; - (void)call:(NSString *)s; @end
@implementation Debouncer
- (instancetype)initWithQueue:(dispatch_queue_t)q { if ((self = [super init])) _q = q; return self; }
- (void)call:(NSString *)s { if (_pending) dispatch_block_cancel(_pending); __weak typeof(self) w = self; _pending = dispatch_block_create(0, ^{ typeof(self) me = w; if (me.action) me.action(s); }); dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 20 * NSEC_PER_MSEC), _q, _pending); }
@end
@interface Progress2 : NSObject { dispatch_source_t _s; unsigned long _sum; } @property (readonly) unsigned long sum; @property (copy) void (^full)(void); @end
@implementation Progress2
- (instancetype)initOn:(dispatch_queue_t)q goal:(unsigned long)goal { if ((self = [super init])) { _s = dispatch_source_create(DISPATCH_SOURCE_TYPE_DATA_ADD, 0, 0, q); __unsafe_unretained Progress2 *me = self; dispatch_source_set_event_handler(_s, ^{ me->_sum += dispatch_source_get_data(me->_s); if (me->_sum == goal && me.full) me.full(); }); dispatch_resume(_s); } return self; }
- (void)add:(unsigned long)n { dispatch_source_merge_data(_s, n); }
- (unsigned long)sum { return _sum; }
- (void)dealloc { dispatch_source_cancel(_s); }
@end
@interface Limiter : NSObject { dispatch_source_t _t; NSMutableArray *_jobs; dispatch_queue_t _q; } @end
@implementation Limiter
- (instancetype)init { if ((self = [super init])) { _jobs = [NSMutableArray array]; _q = dispatch_queue_create("limit", DISPATCH_QUEUE_SERIAL); _t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, _q); dispatch_source_set_timer(_t, dispatch_time(DISPATCH_TIME_NOW, 0), 2 * NSEC_PER_MSEC, 0); __unsafe_unretained Limiter *me = self; dispatch_source_set_event_handler(_t, ^{ if (me->_jobs.count == 0) return; void (^j)(void) = me->_jobs[0]; [me->_jobs removeObjectAtIndex:0]; j(); }); dispatch_resume(_t); } return self; }
- (void)push:(void (^)(void))j { void (^c)(void) = [j copy]; dispatch_async(_q, ^{ [self->_jobs addObject:c]; }); }
- (void)close { dispatch_source_cancel(_t); dispatch_sync(_q, ^{ }); }
@end
int main(void) { @autoreleasepool {
  dispatch_queue_t q = dispatch_queue_create("work", DISPATCH_QUEUE_SERIAL); dispatch_semaphore_t s = dispatch_semaphore_create(0);
  Debouncer *d = [[Debouncer alloc] initWithQueue:q]; NSMutableArray *got = [NSMutableArray array]; d.action = ^(NSString *x) { [got addObject:x]; dispatch_semaphore_signal(s); }; [d call:@"a"]; [d call:@"ab"]; [d call:@"abc"]; dispatch_semaphore_wait(s, DISPATCH_TIME_FOREVER); [d call:@"z"]; dispatch_semaphore_wait(s, DISPATCH_TIME_FOREVER); printf("%s\n", [got componentsJoinedByString:@","].UTF8String);
  Progress2 *p = [[Progress2 alloc] initOn:q goal:55]; p.full = ^{ dispatch_semaphore_signal(s); }; dispatch_apply(10, dispatch_get_global_queue(0, 0), ^(size_t i) { [p add:i + 1]; }); dispatch_semaphore_wait(s, DISPATCH_TIME_FOREVER); __block unsigned long v = 0; dispatch_sync(q, ^{ v = p.sum; }); printf("%lu\n", v);
  Limiter *l = [Limiter new]; __block NSString *order = @""; for (int i = 0; i < 5; i++) [l push:^{ order = [order stringByAppendingFormat:@"%d", i]; if (i == 4) dispatch_semaphore_signal(s); }]; dispatch_semaphore_wait(s, DISPATCH_TIME_FOREVER); [l close]; printf("%s\n", order.UTF8String);
} return 0; }
