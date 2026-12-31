// expect TRAP 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
__builtin_trap();
} return 0; }
