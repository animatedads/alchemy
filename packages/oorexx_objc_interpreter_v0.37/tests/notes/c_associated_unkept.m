// expect ASSOCIATED_UNKEPT 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
static char k;
int main(void) { @autoreleasepool {
objc_setAssociatedObject(@"a", &k, [NSObject new], OBJC_ASSOCIATION_ASSIGN);
} return 0; }
