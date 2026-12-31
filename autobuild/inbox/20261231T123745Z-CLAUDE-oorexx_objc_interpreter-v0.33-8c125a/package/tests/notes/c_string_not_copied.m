// expect STRING_NOT_COPIED 5
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface A : NSObject
@property (strong) NSString *s;
@end @implementation A @end
int main(void) { @autoreleasepool {
[A new];
} return 0; }
