// expect RETHROW 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
@throw;
} return 0; }
