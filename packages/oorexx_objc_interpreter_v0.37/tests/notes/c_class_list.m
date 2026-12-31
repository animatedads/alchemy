// expect CLASS_LIST 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
unsigned n; Class *l = objc_copyClassList(&n); free(l);
} return 0; }
