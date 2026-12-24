// expect DATA_RACE 7
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
int main() { @autoreleasepool {
  __block int n = 0; dispatch_group_t g = dispatch_group_create(); dispatch_queue_t q = dispatch_get_global_queue(0, 0);
  dispatch_group_async(g, q, ^{ n += 1; });
  dispatch_group_async(g, q, ^{ n += 1; });
  dispatch_group_wait(g, DISPATCH_TIME_FOREVER); printf("%d\n", n); } return 0; }
