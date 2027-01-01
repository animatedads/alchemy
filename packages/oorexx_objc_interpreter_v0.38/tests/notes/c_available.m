// expect AVAILABLE 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
[[NSFileHandle fileHandleWithStandardInput] availableData];
} return 0; }
