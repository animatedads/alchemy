// expect UNRELATED_POINTERS 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
int a = 1, b = 2; printf("%d", &a < &b);
} return 0; }
