// expect NOTHING 0
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
int main() { @autoreleasepool { __block int n = 0; __block int k = 0; NSObject *key = [NSObject new]; dispatch_group_t g = dispatch_group_create(); dispatch_queue_t s = dispatch_queue_create("s", 0);
  for (int i = 0; i < 3; i++) { dispatch_group_async(g, s, ^{ n++; }); dispatch_group_async(g, dispatch_get_global_queue(0, 0), ^{ @synchronized (key) { k++; } }); }
  dispatch_group_wait(g, DISPATCH_TIME_FOREVER); printf("%d\n", n + k); } return 0; }
