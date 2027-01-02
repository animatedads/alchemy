#import <Foundation/Foundation.h>
#include <string.h>
#include <stdlib.h>
#include <ctype.h>
/* the C side of Objective-C: structs, unions, bits, function pointers, a matrix, a hash table, strings */
#define COUNT(a) (sizeof(a) / sizeof((a)[0]))
#define MAX3(a, b, c) ({ __typeof__(a) _a = (a); __typeof__(b) _b = (b); __typeof__(c) _c = (c); _a > _b ? (_a > _c ? _a : _c) : (_b > _c ? _b : _c); })
typedef struct { double re, im; } Cx;
static inline Cx cmul(Cx a, Cx b) { return (Cx){a.re * b.re - a.im * b.im, a.re * b.im + a.im * b.re}; }
typedef struct Pair { char *key; int n; struct Pair *next; } Pair;
typedef struct { Pair *slot[17]; size_t used; } Table;
static unsigned djb(const char *s) { unsigned h = 5381; while (*s) h = h * 33 ^ (unsigned char)*s++; return h; }
static int *at(Table *t, const char *k) {
  Pair **p = &t->slot[djb(k) % COUNT(t->slot)];
  for (; *p; p = &(*p)->next) if (!strcmp((*p)->key, k)) return &(*p)->n;
  *p = calloc(1, sizeof **p); (*p)->key = strdup(k); t->used++; return &(*p)->n;
}
static int byCount(const void *a, const void *b) { const Pair *x = *(Pair *const *)a, *y = *(Pair *const *)b; return x->n != y->n ? y->n - x->n : strcmp(x->key, y->key); }
typedef union { float f; uint32_t u; struct { uint32_t frac : 23, exp : 8, sign : 1; } b; } FBits;
typedef NSInteger (*Step)(id, SEL, NSInteger);
typedef NS_OPTIONS(uint8_t, Rights) { RRead = 1 << 0, RWrite = 1 << 1, RRun = 1 << 2, RAll = RRead | RWrite | RRun };
@interface Counter : NSObject { NSInteger _sum; } - (NSInteger)add:(NSInteger)n; @end
@implementation Counter - (NSInteger)add:(NSInteger)n { return _sum += n; } @end
static void mat(int n, double (*m)[n], double (*fn)(int, int)) { for (int i = 0; i < n; i++) for (int j = 0; j < n; j++) m[i][j] = fn(i, j); }
static double hilbert(int i, int j) { return 1.0 / (i + j + 1); }
int main(void) {
  @autoreleasepool {
    char text[] = "the cat and the dog and the bird; a cat, a dog"; Table t = {0};
    for (char *w = strtok(text, " ;,"); w; w = strtok(NULL, " ;,")) ++*at(&t, w);
    Pair *list[32]; int n = 0; for (size_t i = 0; i < COUNT(t.slot); i++) for (Pair *p = t.slot[i]; p; p = p->next) list[n++] = p;
    qsort(list, n, sizeof *list, byCount); for (int i = 0; i < n; i++) printf("%s=%d%c", list[i]->key, list[i]->n, i + 1 < n ? ' ' : '\n');
    for (int i = 0; i < n; i++) { free(list[i]->key); free(list[i]); }
    Cx z = {0, 1}, r = {1, 0}; for (int i = 0; i < 7; i++) r = cmul(r, z); printf("%g %g\n", r.re, r.im);
    FBits b = {.f = -6.25f}; printf("%08x %u %u %06x\n", b.u, b.b.sign, b.b.exp, b.b.frac);
    double m[3][3]; mat(3, m, hilbert); double tr = 0; for (int i = 0; i < 3; i++) tr += m[i][i]; printf("%.10f %zu\n", tr, sizeof m);
    Counter *c = [Counter new]; Step s = (Step)[c methodForSelector:@selector(add:)]; for (int i = 1; i <= 4; i++) s(c, @selector(add:), i * i); printf("%ld\n", (long)[c add:0]);
    Rights x = RAll & ~RWrite; printf("%d %s %d\n", x, x & RRun ? "run" : "-", MAX3(3, 9, 4));
    NSPoint p = NSMakePoint(1.5, -2); NSRect q = NSInsetRect(NSMakeRect(0, 0, 10, 20), 1, 2); printf("%s %s %d\n", NSStringFromPoint(p).UTF8String, NSStringFromRect(q).UTF8String, NSPointInRect(NSMakePoint(9, 18), q));
    NSValue *v = [NSValue valueWithBytes:&z objCType:@encode(Cx)]; Cx y; [v getValue:&y]; printf("%s %g\n", v.objCType, y.im);
    char buf[24]; int k = snprintf(buf, sizeof buf, "%-6s|%+05d|%#x|%.3s", "ab", 42, 255, "xyzzy"); printf("%s %d\n", buf, k);
    int (^fib)(int); __block __weak int (^weakFib)(int); weakFib = fib = ^int(int i) { return i < 2 ? i : weakFib(i - 1) + weakFib(i - 2); }; printf("%d\n", fib(12));
    goto end; printf("never\n");
end:
    for (const char *h = "Hello, World"; *h; h++) putchar(isupper(*h) ? tolower(*h) : toupper(*h)); putchar('\n');
    long long big = LLONG_MAX; unsigned char uc = 250; uc += 10; printf("%lld %d %d %u\n", big, uc, (signed char)200, (unsigned)-1); 
  }
  return 0;
}
