// expect MALLOC_SIZE 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
int *p = malloc(7); free(p);
} return 0; }
