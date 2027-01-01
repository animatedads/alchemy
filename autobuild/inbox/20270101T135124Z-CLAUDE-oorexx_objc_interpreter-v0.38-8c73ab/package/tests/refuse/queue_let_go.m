// expect FREED_SUSPENDED 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { dispatch_queue_t q = dispatch_queue_create("a", NULL);
  dispatch_suspend(q); q = nil;
} return 0; }
