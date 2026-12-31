// expect NOTHING 0
#import <Foundation/Foundation.h>
@interface A : NSObject { NSString *_t, *_u, *_v; } @end
@implementation A
- (void)setT:(NSString *)t { if (_t != t) { _t = [t copy]; } }
- (void)setU:(NSString *)t { if (t == _u) return; _u = t; }
- (void)setV:(NSString *)t { if (self->_v != t) self->_v = t; }
@end
void more(void);
int main(void) { @autoreleasepool { A *a = [A new]; for (NSString *s in @[@"a", @"b", @"a"]) { NSString *m = [NSMutableString stringWithString:s]; [a setT:m]; [a setU:m]; [a setV:m]; }
 dispatch_queue_t q = dispatch_queue_create("q", 0); __block int n = 0; dispatch_suspend(q); dispatch_async(q, ^{ n++; }); [NSThread sleepForTimeInterval:0.01]; printf("%d\n", n); dispatch_resume(q); dispatch_sync(q, ^{}); printf("%d\n", n); more();
 } return 0; }
void more(void) { __block int k = 0; NSOperationQueue *q = [NSOperationQueue new]; q.suspended = YES; [q addOperationWithBlock:^{ k++; }]; k = 5; q.suspended = NO; [q waitUntilAllOperationsAreFinished]; printf("%d\n", k); }
