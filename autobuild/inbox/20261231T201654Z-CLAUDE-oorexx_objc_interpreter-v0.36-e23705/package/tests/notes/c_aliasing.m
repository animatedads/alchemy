// expect ALIASING 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
float f = 1; int i = *(int *)&f; printf("%d", i);
} return 0; }
