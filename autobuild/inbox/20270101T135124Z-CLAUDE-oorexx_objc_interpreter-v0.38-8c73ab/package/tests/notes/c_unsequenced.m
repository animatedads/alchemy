// expect UNSEQUENCED 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
int i = 1; int j = i++ + i; printf("%d", j);
} return 0; }
