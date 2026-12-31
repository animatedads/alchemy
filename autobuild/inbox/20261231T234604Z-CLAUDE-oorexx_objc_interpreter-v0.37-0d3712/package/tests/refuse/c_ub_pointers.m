// expect UB_POINTERS 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
int a[2] = {0}, b[2] = {0}; printf("%d", (int)(&a[1] - &b[0]));
} return 0; }
