// expect BAD_POINTER 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
int *p = (int *)1234; printf("%d", *p);
} return 0; }
