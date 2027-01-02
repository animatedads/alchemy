// expect SWIZZLED_FOUNDATION 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface NSString (X) - (id)x_up; @end @implementation NSString (X) - (id)x_up { return @"x"; } @end
int main(void) { @autoreleasepool {
method_exchangeImplementations(class_getInstanceMethod([NSString class], @selector(uppercaseString)), class_getInstanceMethod([NSString class], @selector(x_up)));
} return 0; }
