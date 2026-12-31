// expect DATA_RACE 6
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
int main() { @autoreleasepool { __block int n = 0; dispatch_group_t g = dispatch_group_create();
  dispatch_group_async(g, dispatch_get_global_queue(0, 0), ^{
    int k = n; (void)k; });
  n = 2;
  dispatch_group_wait(g, DISPATCH_TIME_FOREVER); printf("%d\n", n); } return 0; }
