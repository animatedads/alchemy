// expect DATA_RACE 7
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
int main() { @autoreleasepool {
  NSMutableArray *a = [NSMutableArray array]; dispatch_queue_t q = dispatch_get_global_queue(0, 0);
  dispatch_apply(3, q, ^(size_t i) {
    [a addObject:@(i)]; });
  printf("%lu\n", (unsigned long)a.count); } return 0; }
