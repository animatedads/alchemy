#import <Foundation/Foundation.h>
@interface Op : NSOperation @end
@implementation Op
- (void)main { if (self.cancelled) { printf("cancelled\n"); return; } printf("runs %d %d\n", self.executing, self.finished); }
@end
@interface T : NSObject @property BOOL valid; @end
@implementation T @end
int main(void) { @autoreleasepool {
 Op *a = [Op new]; [a start]; printf("%d %d %d\n", a.finished, a.cancelled, a.executing); a = [Op new]; [a cancel]; printf("%d\n", a.cancelled);
 NSOperationQueue *q = [NSOperationQueue new]; printf("%d\n", q.suspended); NSOperation *none = nil; printf("%d %d\n", none.cancelled, _Generic(none.finished, BOOL: 1, default: 2));
 T *t = [T new]; t.valid = YES; printf("%d %d\n", t.valid, [NSURL fileURLWithPath:@"/tmp"].fileURL);
 printf("%d\n", [NSThread currentThread].mainThread);
} return 0; }
