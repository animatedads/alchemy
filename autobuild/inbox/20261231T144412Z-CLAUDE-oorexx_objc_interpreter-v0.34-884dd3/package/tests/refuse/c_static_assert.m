// expect STATIC_ASSERT 4
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
_Static_assert(1 == 2, "no");
int main(void) { @autoreleasepool {
printf("x");
} return 0; }
