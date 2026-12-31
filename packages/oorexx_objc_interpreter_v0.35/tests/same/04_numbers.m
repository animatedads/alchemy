#import <Foundation/Foundation.h>
struct P { int x, y; double w; };
typedef struct { struct P a; int n[3]; } Q;
typedef NS_ENUM(NSInteger, Colour) { Red, Green = 5, Blue };
int main() {
  double d = 0; for (int i = 0; i < 10; i++) d += 0.1;
  printf("%d %.17g %f %e %g\n", d == 1.0, d, d, d * 1e10, d / 3);
  float f = 0.1f; printf("%.10f %d\n", f, f == 0.1);
  unsigned u = 0; u--; printf("%u %x %d\n", u, u, (int)(u > 5));
  printf("%d %d %d %d\n", -7 / 2, -7 % 2, -7 >> 1, 7 & ~2);
  unsigned char c = 250; c += 10; short s = (short)70000; printf("%d %d %ld\n", c, s, (long)1 << 40);
  printf("%5d|%-5d|%05d|%+d|%x|%X|%#x|%o|%c|%s|%%|%8.3f|%-8.2f|\n", 42, 42, 42, 42, 255, 255, 255, 8, 'A', "str", 3.14159, 2.5);
  struct P p = {1, 2, 3.5}, q = p; q.x = 9; struct P *r = &p; r->y = 7;
  printf("%d %d %d %.1f\n", p.x, p.y, q.x, q.w);
  Q z = {{4, 5, 6}, {7, 8, 9}}; Q y = z; y.n[1] = 80; printf("%d %d %d\n", z.n[1], y.n[1], z.a.y);
  int a[5] = {1, 2, 3}; int *t = a; t += 2; *t = 30; printf("%d %d %d %ld\n", a[2], a[4], *(t - 1), (long)(t - a));
  Colour k = Blue; switch (k) { case Red: printf("red\n"); case Green: printf("green\n"); break; case Blue: printf("blue\n"); default: printf("fell\n"); }
  int i = 0; do { if (i == 2) continue; if (i == 4) break; printf("%d ", i); } while (++i < 10); printf("%d\n", i);
  printf("%d %d %d\n", (1, 2), 5 > 3 ? 1 : 2, !0);
  printf("%s %s %s\n", [[@0.1 description] UTF8String], [[@(1.0 / 3) stringValue] UTF8String], [[@1e20 description] UTF8String]);
  printf("%s %s %s\n", [[@(7) description] UTF8String], [[@YES description] UTF8String], [[@(-3L) stringValue] UTF8String]);
  printf("%lu %lu %lu\n", (unsigned long)sizeof(int), (unsigned long)sizeof(struct P), (unsigned long)sizeof(a));
  printf("%d %ld %.2f %d\n", [@"42abc" intValue], (long)[@"-17" integerValue], [@"3.75xyz" doubleValue], [@"yes" boolValue]);
  return 0;
}
