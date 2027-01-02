// expect UB_DIVISION 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
int n = 0; printf("%d", 1 / n);
} return 0; }
