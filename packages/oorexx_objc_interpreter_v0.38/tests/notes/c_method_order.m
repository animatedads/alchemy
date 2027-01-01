// expect METHOD_ORDER 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface A : NSObject - (void)f; - (void)g; @end @implementation A - (void)f { } - (void)g { } @end
int main(void) { @autoreleasepool {
unsigned n; Method *l = class_copyMethodList([A class], &n); free(l);
} return 0; }
