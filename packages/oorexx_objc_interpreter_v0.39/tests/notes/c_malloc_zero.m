// expect MALLOC_ZERO 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
void *p = malloc(0); free(p);
} return 0; }
