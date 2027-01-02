// expect SHIFT_OVERFLOW 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
int n = 1; printf("%d", n << 31);
} return 0; }
