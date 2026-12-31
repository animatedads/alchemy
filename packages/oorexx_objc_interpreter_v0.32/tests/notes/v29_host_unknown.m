// expect HOST_UNKNOWN 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSHost *h;
h = [NSHost hostWithName:@"nosuch.example"]; printf("%d\n", h.address == nil); } return 0; }
