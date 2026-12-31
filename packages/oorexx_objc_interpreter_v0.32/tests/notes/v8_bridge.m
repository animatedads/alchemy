// expect LEAK 4
#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{
void*p=(__bridge_retained void*)[NSObject new]; (void)p; } return 0; }
