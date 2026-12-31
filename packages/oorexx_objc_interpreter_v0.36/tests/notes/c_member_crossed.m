// expect MEMBER_CROSSED 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
struct { int a, b; } s = {1, 2}; char *p = (char *)&s.a; printf("%d", p[4]);
} return 0; }
