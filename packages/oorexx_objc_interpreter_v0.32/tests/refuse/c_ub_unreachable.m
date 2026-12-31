// expect UB_UNREACHABLE 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
__builtin_unreachable();
} return 0; }
