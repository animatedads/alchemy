// expect GROUP_LEFT_TWICE 5
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
int main() { @autoreleasepool { dispatch_group_t g = dispatch_group_create(); dispatch_group_enter(g); dispatch_group_leave(g);
  dispatch_group_leave(g); } return 0; }
