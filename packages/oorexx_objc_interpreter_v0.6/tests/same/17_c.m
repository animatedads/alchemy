#import <Foundation/Foundation.h>
#if defined(__OBJC__) && !defined(NOPE) || 0
#define YESIT 1
#elif 1
#define YESIT 2
#endif
struct P { char c; int a[3]; int x, y; }; struct Q { char c; struct P p; double d[2]; char z; };
typedef int (*Op)(int, int);
static int add(int a, int b) { return a + b; } static int mul(int a, int b) { return a * b; }
static Op pick(char c) { return c == '+' ? add : mul; }
static int fold(int *v, int n, Op f) { int r = v[0]; for (int i = 1; i < n; i++) r = f(r, v[i]); return r; }
@interface K : NSObject @property (class, readonly) int count; @property (class) NSString *name; + (int)bump; @end
static int kc; static NSString *kn;
@implementation K + (int)count { return kc; } + (int)bump { return ++kc; } + (NSString *)name { return kn; } + (void)setName:(NSString *)n { kn = n; } @end
int main() { @autoreleasepool {
  printf("%lu %lu %d\n", sizeof(struct P), sizeof(struct Q), YESIT);
  int v[] = {2, 3, 4}; printf("%d %d %d\n", fold(v, 3, add), fold(v, 3, pick('*')), pick('+') == add);
  int (*t[2])(int, int) = {add, mul}; printf("%d %d %d\n", t[0](5, 6), (*t[1])(5, 6), t[1] != NULL);
  char buf[16] = "hello"; buf[0] = 'J'; char *p = buf; while (*p) p++; printf("%s %ld %c\n", buf, (long)(p - buf), p[-1]);
  const char *s = "words"; int n = 0; for (const char *q = s; *q; ++q) n += *q; printf("%d %s\n", n, s + 2);
  strcat(buf, " w"); printf("%s %lu %lu\n", buf, strlen(buf), sizeof buf); snprintf(buf, sizeof(buf), "%d-%s", 42, "abcdefghijklmnop"); printf("%s\n", buf);
  K.name = @"kay"; [K bump]; printf("%d %s %d\n", K.count, [K.name UTF8String], 017 + 0x10);
  NSString *z = [NSString stringWithUTF8String:buf]; printf("%s %d %c\n", [[z uppercaseString] UTF8String], atoi("77x"), toupper('q'));
  void *any = (__bridge void *)z; NSString *back = (__bridge NSString *)any; printf("%d\n", [back isEqualToString:z]);
} return 0; }
