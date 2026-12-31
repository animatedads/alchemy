// expect NUMBER_IDENTITY 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
NSNumber *a = @1, *b = @1; printf("%d", a == b);
} return 0; }
