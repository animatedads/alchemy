// expect NSInvalidArgumentException 4
#import <Foundation/Foundation.h>
int main(){ @autoreleasepool{ NSURL*u=nil;
[NSURL URLWithString:nil]; (void)u; } return 0; }
