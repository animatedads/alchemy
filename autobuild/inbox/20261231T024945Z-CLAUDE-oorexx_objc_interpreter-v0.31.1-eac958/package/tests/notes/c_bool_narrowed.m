// expect BOOL_NARROWED 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
int n = 256; BOOL b = n; printf("%d", b);
} return 0; }
