// expect NEVER_RUN 5
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
int main() { @autoreleasepool { __block int n = 0;
  dispatch_async(dispatch_get_global_queue(0, 0), ^{ n = 1; }); } return 0; }
