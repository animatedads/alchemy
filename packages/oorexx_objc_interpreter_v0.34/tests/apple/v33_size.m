#import <Foundation/Foundation.h>
typedef struct { char c; double d; short s; } T1; typedef struct { T1 a; char z[3]; int *p; } T2; typedef union { char c[9]; int i; } U1;
static void show(const char *t) { NSUInteger s = 99, a = 99; const char *r = NSGetSizeAndAlignment(t, &s, &a); printf("%s -> %lu %lu [%s]\n", t, (unsigned long)s, (unsigned long)a, r); }
int main(void) { @autoreleasepool {
show(@encode(T1)); show(@encode(T2)); show(@encode(U1)); show(@encode(NSRect)); show(@encode(id)); show(@encode(SEL)); show(@encode(Class)); show(@encode(char *)); show(@encode(int **)); show(@encode(float[7])); show(@encode(BOOL)); show(@encode(long double)); show(@encode(unsigned short)); show("r*i"); show("^{T1=cds}q"); show("@?i"); show("{e=}c"); show("[2{p=ic}]"); show(@encode(NSEdgeInsets)); show(@encode(void (*)(void)));
NSMutableString *all = [NSMutableString string]; const char *p = "c@:{CGPoint=dd}[3i]q"; while (*p) { NSUInteger s; p = NSGetSizeAndAlignment(p, &s, NULL); [all appendFormat:@"%lu ", (unsigned long)s]; } printf("%s\n", [all UTF8String]);
NSValue *v = [NSValue valueWithEdgeInsets:NSEdgeInsetsMake(1,2,3,4)]; NSValue *w = [NSValue valueWithEdgeInsets:NSEdgeInsetsMake(1,2,3,4)]; printf("%d %d\n", [v isEqual:w], [v isEqualToValue:[NSValue valueWithEdgeInsets:NSEdgeInsetsZero]]); NSEdgeInsets e = NSEdgeInsetsZero; e.left = 7; NSEdgeInsets g; [v getValue:&g]; printf("%g %g\n", e.left + e.top, g.bottom);
@try { NSUInteger s; NSGetSizeAndAlignment("y", &s, NULL); printf("no\n"); } @catch (NSException *x) { printf("%s\n", [[x name] UTF8String]); }
} return 0; }
