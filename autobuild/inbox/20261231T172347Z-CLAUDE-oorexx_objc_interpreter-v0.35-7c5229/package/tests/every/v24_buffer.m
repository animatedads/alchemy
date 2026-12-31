#import <Foundation/Foundation.h>
#include <dispatch/dispatch.h>
@interface Buffer : NSObject - (void)put:(int)x; - (int)take; @end
@implementation Buffer { NSCondition *_c; NSMutableArray *_q; }
- (instancetype)init { if (self = [super init]) { _c = [NSCondition new]; _q = [NSMutableArray new]; } return self; }
- (void)put:(int)x { [_c lock]; while (_q.count >= 2) [_c wait]; [_q addObject:@(x)]; [_c signal]; [_c unlock]; }
- (int)take { [_c lock]; while (_q.count == 0) [_c wait]; int x = [_q[0] intValue]; [_q removeObjectAtIndex:0]; [_c signal]; [_c unlock]; return x; }
@end
int main(void) { @autoreleasepool {
  Buffer *b = [Buffer new]; dispatch_group_t g = dispatch_group_create(); dispatch_queue_t q = dispatch_get_global_queue(0, 0);
  __block int sum = 0;
  dispatch_group_async(g, q, ^{ for (int i = 1; i <= 10; i++) [b put:i]; });
  dispatch_group_async(g, q, ^{ for (int i = 0; i < 10; i++) sum += [b take]; });
  dispatch_group_wait(g, DISPATCH_TIME_FOREVER); printf("%d\n", sum);
  dispatch_semaphore_t odd = dispatch_semaphore_create(1), even = dispatch_semaphore_create(0); NSMutableString *s = [NSMutableString new];
  dispatch_group_async(g, q, ^{ for (int i = 1; i < 10; i += 2) { dispatch_semaphore_wait(odd, DISPATCH_TIME_FOREVER); [s appendFormat:@"%d ", i]; dispatch_semaphore_signal(even); } });
  dispatch_group_async(g, q, ^{ for (int i = 2; i <= 10; i += 2) { dispatch_semaphore_wait(even, DISPATCH_TIME_FOREVER); [s appendFormat:@"%d ", i]; dispatch_semaphore_signal(odd); } });
  dispatch_group_wait(g, DISPATCH_TIME_FOREVER); puts(s.UTF8String);
} return 0; }
