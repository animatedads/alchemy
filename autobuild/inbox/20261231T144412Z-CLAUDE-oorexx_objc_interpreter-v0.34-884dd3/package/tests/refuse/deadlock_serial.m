// expect DEADLOCK 6
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
int main() { @autoreleasepool { dispatch_queue_t q = dispatch_queue_create("q", DISPATCH_QUEUE_SERIAL);
  dispatch_sync(q, ^{ 
    dispatch_sync(q, ^{ printf("never\n"); }); }); } return 0; }
