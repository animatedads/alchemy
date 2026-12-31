// expect UNSAFE_PROPERTY 5
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface A : NSObject
@property (unsafe_unretained) id s;
@end @implementation A @end
int main(void) { @autoreleasepool {
[A new];
} return 0; }
