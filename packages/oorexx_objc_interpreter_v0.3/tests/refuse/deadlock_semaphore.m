// expect DEADLOCK 5
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
int main() { @autoreleasepool { dispatch_semaphore_t s = dispatch_semaphore_create(0);
  dispatch_semaphore_wait(s, DISPATCH_TIME_FOREVER); } return 0; }
