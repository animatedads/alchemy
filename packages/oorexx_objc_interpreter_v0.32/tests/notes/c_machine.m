// expect MACHINE 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[NSProcessInfo processInfo].processorCount;
} return 0; }
