// expect DEADLOCK 5
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
int main() { @autoreleasepool {
  dispatch_sync(dispatch_get_main_queue(), ^{ printf("never\n"); }); } return 0; }
