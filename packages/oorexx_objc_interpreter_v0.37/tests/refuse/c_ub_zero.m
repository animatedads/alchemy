// expect UB_ZERO 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
unsigned n = 0; printf("%d", __builtin_clz(n));
} return 0; }
