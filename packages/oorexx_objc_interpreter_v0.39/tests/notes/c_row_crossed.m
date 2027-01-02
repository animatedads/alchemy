// expect ROW_CROSSED 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
int m[2][2] = {{1, 2}, {3, 4}}; int *p = &m[0][0]; printf("%d", p[2]);
} return 0; }
