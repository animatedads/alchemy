// expect DATA_RACE 20
#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
@interface A : NSOperation @property (nonatomic, getter=isExecuting) BOOL executing; @property (nonatomic, getter=isFinished) BOOL finished; @property (copy) NSString *n; @property double wait; @end
@implementation A @synthesize executing = _executing, finished = _finished;
- (void)setExecuting:(BOOL)x { [self willChangeValueForKey:@"isExecuting"]; _executing = x; [self didChangeValueForKey:@"isExecuting"]; }
- (void)setFinished:(BOOL)x { [self willChangeValueForKey:@"isFinished"]; _finished = x; [self didChangeValueForKey:@"isFinished"]; }
- (BOOL)isConcurrent { return YES; }
- (void)start { if (self.isCancelled) { printf("%s cancelled\n", self.n.UTF8String); self.finished = YES; return; } self.executing = YES; printf("%s starts\n", self.n.UTF8String);
 dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(self.wait * NSEC_PER_SEC)), dispatch_get_global_queue(0, 0), ^{ printf("%s ends\n", self.n.UTF8String); self.executing = NO; self.finished = YES; }); }
@end
@interface S : NSOperation @end @implementation S - (void)start { printf("s %d\n", self.isExecuting); [super start]; printf("t %d\n", self.isFinished); } - (void)main { printf("m %d\n", self.isExecuting); } @end
@interface R : NSOperation @property (nonatomic) BOOL go; @end @implementation R - (BOOL)isReady { return [super isReady] && _go; } - (void)main { printf("ready\n"); } @end
int main(void) { @autoreleasepool {
 NSOperationQueue *q = [NSOperationQueue new]; q.maxConcurrentOperationCount = 1; A *a[3]; for (int i = 0; i < 3; i++) { a[i] = [A new]; a[i].n = [NSString stringWithFormat:@"a%d", i]; a[i].wait = 0.03 - 0.01 * i; [q addOperation:a[i]]; }
 [a[2] cancel]; [q waitUntilAllOperationsAreFinished]; printf("%d %d\n", (int)q.operationCount, a[0].isFinished);
 S *s = [S new]; [q addOperation:s]; [s waitUntilFinished];
 A *x = [A new]; x.n = @"x"; x.wait = 0.01; NSBlockOperation *b = [NSBlockOperation blockOperationWithBlock:^{ printf("after x\n"); }]; [b addDependency:x]; __block BOOL over = NO; NSOperationQueue *p = [NSOperationQueue new]; [p addOperation:b]; [p addOperation:x]; [b waitUntilFinished];
 R *r = [R new]; [p addOperation:r]; [NSThread sleepForTimeInterval:0.02]; printf("not yet\n"); [r willChangeValueForKey:@"isReady"]; r.go = YES; [r didChangeValueForKey:@"isReady"]; [r waitUntilFinished];
 A *m = [A new]; m.n = @"m"; m.wait = 0.01; [m start]; while (!m.isFinished) [NSThread sleepForTimeInterval:0.005]; printf("%d\n", over);
 } return 0; }
