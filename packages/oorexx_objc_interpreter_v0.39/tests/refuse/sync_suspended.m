// expect DEADLOCK 5
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { dispatch_queue_t q = dispatch_queue_create("a", NULL);
  dispatch_suspend(q);
  dispatch_sync(q, ^{ });
} return 0; }
