// expect UB_LONGJMP 7
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <setjmp.h>
static jmp_buf j; static void f(void) { setjmp(j); }
int main(void) { @autoreleasepool {
f(); longjmp(j, 1);
} return 0; }
