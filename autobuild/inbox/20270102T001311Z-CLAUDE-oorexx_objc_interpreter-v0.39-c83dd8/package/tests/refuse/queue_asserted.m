// expect ASSERT 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { dispatch_queue_t q = dispatch_queue_create("a", NULL);
  dispatch_assert_queue(q);
} return 0; }
