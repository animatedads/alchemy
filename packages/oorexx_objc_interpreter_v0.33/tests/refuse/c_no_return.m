// expect NO_RETURN 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
int f(int x) { if (x) return 1; }
int main(void) { @autoreleasepool {
printf("%d", f(0));
} return 0; }
