// expect PADDING 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
struct { char c; int i; } s; memset(&s, 0, 0); s.c = 1; s.i = 2; unsigned char *p = (void *)&s; printf("%d", p[1]);
} return 0; }
