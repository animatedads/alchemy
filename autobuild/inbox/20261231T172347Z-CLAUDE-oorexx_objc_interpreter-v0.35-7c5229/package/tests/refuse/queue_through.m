// expect DEADLOCK 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { dispatch_queue_t q = dispatch_queue_create("a", NULL);
  dispatch_queue_t c = dispatch_queue_create_with_target("c", NULL, q); dispatch_sync(q, ^{ dispatch_sync(c, ^{ }); });
} return 0; }
