#import <Foundation/Foundation.h>
#include <stdio.h>
#import <objc/runtime.h>
__attribute__((objc_root_class)) @interface R { Class isa; int n; } + (id)make:(int)n; - (int)n; @end @implementation R + (id)make:(int)n { R *r = class_createInstance(self, 0); r->n = n; return r; } - (int)n { return n; } @end
int main(void) { R *r = [R make:5]; printf("%d\n", [r n]); return 0; }
