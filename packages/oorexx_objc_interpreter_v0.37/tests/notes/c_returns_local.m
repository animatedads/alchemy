// expect RETURNS_LOCAL 4
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
int *f(void) { int x = 1; return &x; }
int main(void) { @autoreleasepool {
f();
} return 0; }
