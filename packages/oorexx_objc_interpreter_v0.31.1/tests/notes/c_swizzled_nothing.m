// expect SWIZZLED_NOTHING 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
method_exchangeImplementations(NULL, NULL);
} return 0; }
