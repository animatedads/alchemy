// expect UB_OVERLAP 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
char b[8] = "abcdef"; memcpy(b + 1, b, 4);
} return 0; }
