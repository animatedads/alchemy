#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
@interface Op : NSOperation { BOOL _ex, _fin; } @property int out; @end
@implementation Op - (BOOL)isAsynchronous { return YES; } - (BOOL)isExecuting { return _ex; } - (BOOL)isFinished { return _fin; }
- (void)start { [self willChangeValueForKey:@"isExecuting"]; _ex = YES; [self didChangeValueForKey:@"isExecuting"]; dispatch_async(dispatch_get_global_queue(0, 0), ^{ self.out = 9; [self willChangeValueForKey:@"isExecuting"]; [self willChangeValueForKey:@"isFinished"]; self->_ex = NO; self->_fin = YES; [self didChangeValueForKey:@"isExecuting"]; [self didChangeValueForKey:@"isFinished"]; }); } @end
@interface Q : NSObject @end @implementation Q { NSMutableArray *_i; NSCondition *_c; } - (id)init { self = [super init]; if (self) { _i = [NSMutableArray new]; _c = [NSCondition new]; } return self; }
- (void)put:(id)x { [_c lock]; [_i addObject:x]; [_c signal]; [_c unlock]; } - (id)take { [_c lock]; while (_i.count == 0) [_c wait]; id x = _i.firstObject; [_i removeObjectAtIndex:0]; [_c unlock]; return x; } @end
@interface Acc : NSObject @property (nonatomic, readonly) double bal; - (BOOL)take:(double)x error:(NSError **)e; @end
@implementation Acc { double _b; } - (double)bal { @synchronized (self) { return _b; } } - (void)put:(double)x { @synchronized (self) { _b += x; } }
- (BOOL)take:(double)x error:(NSError *__autoreleasing *)e { @synchronized (self) { if (x > _b) { if (e) *e = [NSError errorWithDomain:@"Acc" code:3 userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"only %.2f", _b]}]; return NO; } _b -= x; return YES; } } @end
int main(void) { @autoreleasepool {
 NSOperationQueue *q = [NSOperationQueue new]; q.maxConcurrentOperationCount = 1; Op *a = [Op new]; NSBlockOperation *b = [NSBlockOperation blockOperationWithBlock:^{ printf("b sees %d\n", a.out); }]; [b addDependency:a]; [q addOperations:@[b, a] waitUntilFinished:YES];
 Q *p = [Q new]; NSThread *t = [[NSThread alloc] initWithBlock:^{ for (int i = 0; i < 3; i++) [p put:@(i)]; }]; [t start]; for (int i = 0; i < 3; i++) printf("%d ", [[p take] intValue]); printf("\n");
 Acc *c = [Acc new]; dispatch_apply(10, dispatch_get_global_queue(0, 0), ^(size_t i) { [c put:1]; }); NSError *e = nil; if (![c take:20 error:&e]) printf("%s %ld\n", e.localizedDescription.UTF8String, (long)e.code); printf("%d %.1f\n", [c take:4 error:NULL], c.bal);
 dispatch_queue_t s = dispatch_queue_create("s", DISPATCH_QUEUE_SERIAL); __block int n = 0; for (int i = 0; i < 100; i++) dispatch_async(s, ^{ n++; }); dispatch_sync(s, ^{ printf("%d\n", n); });
 dispatch_group_t g = dispatch_group_create(); __block int x = 0, y = 0; dispatch_group_async(g, dispatch_get_global_queue(0, 0), ^{ x = 2; }); dispatch_group_async(g, dispatch_get_global_queue(0, 0), ^{ y = 3; }); dispatch_group_notify(g, s, ^{ printf("%d\n", x * y); }); dispatch_group_wait(g, DISPATCH_TIME_FOREVER); dispatch_sync(s, ^{});
 NSDate *dl = [NSDate dateWithTimeIntervalSinceNow:2]; __block BOOL ok = NO; dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 10 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ ok = YES; }); while (!ok && dl.timeIntervalSinceNow > 0) [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]]; printf("%d\n", ok);
 } return 0; }
