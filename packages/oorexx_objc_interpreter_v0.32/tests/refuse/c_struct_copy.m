// expect STRUCT_COPY 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface A : NSObject @property NSRange r; @end @implementation A @end
int main(void) { @autoreleasepool {
A *a = [A new]; a.r.location = 3;
} return 0; }
