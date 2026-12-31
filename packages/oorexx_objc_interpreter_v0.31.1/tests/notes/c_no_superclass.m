// expect NO_SUPERCLASS 4
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface A @end @implementation A @end
int main(void) { @autoreleasepool {
printf("x");
} return 0; }
