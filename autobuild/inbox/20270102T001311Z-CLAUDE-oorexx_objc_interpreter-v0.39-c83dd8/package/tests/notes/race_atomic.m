// expect DATA_RACE 9
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface C : NSObject @property (atomic) int n; @end
@implementation C @end
int main() { @autoreleasepool { C *c = [C new]; dispatch_group_t g = dispatch_group_create();
  for (int i = 0; i < 2; i++)
    dispatch_group_async(g, dispatch_get_global_queue(0, 0), ^{
      c.n++; });
  dispatch_group_wait(g, DISPATCH_TIME_FOREVER); printf("%d\n", c.n); } return 0; }
