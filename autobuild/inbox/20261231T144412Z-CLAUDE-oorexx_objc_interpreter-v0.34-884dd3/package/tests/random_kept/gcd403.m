#ifdef __OBJC__
#import <Foundation/Foundation.h>
#else
#include <stdio.h>
#endif
#include <dispatch/dispatch.h>
int main() {
  dispatch_queue_t g = dispatch_get_global_queue(0, 0), s = dispatch_queue_create("s", DISPATCH_QUEUE_SERIAL), t = dispatch_queue_create("t", DISPATCH_QUEUE_SERIAL), c = dispatch_queue_create("c", DISPATCH_QUEUE_CONCURRENT);
  dispatch_group_t gr = dispatch_group_create(); dispatch_semaphore_t m = dispatch_semaphore_create(1);
  __block int v0 = 0; __block int v1 = 1; __block int v2 = 2; __block int v3 = 3;
  dispatch_group_async(gr, t, ^{ int k = v1; (void)k; });
  { v0 += 1; }
  dispatch_group_async(gr, s, ^{ v0 += 9; dispatch_group_async(gr, t, ^{ v2 = v2 + 1; }); });
  dispatch_group_wait(gr, DISPATCH_TIME_FOREVER);
  printf("%d %d %d %d\n", v0, v1, v2, v3); return 0; }
