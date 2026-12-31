// expect PROTOCOL_GAP 5
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@protocol P - (void)f; @end
@interface A : NSObject <P> @end
@implementation A @end
int main(void) { @autoreleasepool {
[A new];
} return 0; }
