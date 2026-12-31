// expect UB_ALIGNMENT 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
char b[8] = {0}; int *p = (int *)(b + 1); printf("%d", *p);
} return 0; }
