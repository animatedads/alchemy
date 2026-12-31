// expect UB_ARRAY_SIZE 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
int n = 0; int a[n]; printf("%d", (int)sizeof a);
} return 0; }
