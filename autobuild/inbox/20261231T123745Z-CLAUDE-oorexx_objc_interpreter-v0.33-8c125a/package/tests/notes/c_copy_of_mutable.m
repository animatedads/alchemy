// expect COPY_OF_MUTABLE 5
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface A : NSObject
@property (copy) NSMutableArray *l;
@end @implementation A @end
int main(void) { @autoreleasepool {
[A new];
} return 0; }
