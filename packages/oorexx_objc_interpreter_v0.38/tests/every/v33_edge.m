#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
NSEdgeInsets e = NSEdgeInsetsMake(1, 2, 3, 4.5); printf("%g %g %g %g %d %d\n", e.top, e.left, e.bottom, e.right, NSEdgeInsetsEqual(e, NSEdgeInsetsZero), NSEdgeInsetsEqual(e, NSEdgeInsetsMake(1,2,3,4.5)));
NSValue *v = [NSValue valueWithEdgeInsets:e]; NSEdgeInsets g = [v edgeInsetsValue]; printf("%g %s %zu\n", g.right, [v objCType], sizeof(NSEdgeInsets));
NSUInteger s, al; const char *r = NSGetSizeAndAlignment("i@d", &s, &al); printf("%lu %lu [%s]\n", (unsigned long)s, (unsigned long)al, r); r = NSGetSizeAndAlignment(@encode(NSRange), &s, &al); printf("%lu %lu [%s]\n", (unsigned long)s, (unsigned long)al, r); r = NSGetSizeAndAlignment("c", &s, NULL); printf("%lu [%s]\n", (unsigned long)s, r); r = NSGetSizeAndAlignment("[5s]q", &s, &al); printf("%lu %lu [%s]\n", (unsigned long)s, (unsigned long)al, r);
} return 0; }
