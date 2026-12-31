// expect POINTER_OUTSIDE 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
int a[2] = {1, 2}; int *p = a + 5; printf("%d", p != NULL);
} return 0; }
