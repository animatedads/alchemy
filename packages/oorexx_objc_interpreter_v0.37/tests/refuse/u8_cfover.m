// expect USE_AFTER_FREE 5
#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{ void*p=(__bridge_retained void*)[NSObject new];
id o=(__bridge_transfer id)p; o=nil;
id q=(__bridge_transfer id)p; NSLog(@"%@",q); } return 0; }
