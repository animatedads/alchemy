#import <Foundation/Foundation.h>
#include <stdarg.h>
/* a game of life, a maze solved by a queue, a heap, varargs, 2-d arrays, function tables, static state */
enum { W = 12, H = 8 };
typedef unsigned char Grid[H][W];
static void step(Grid a, Grid b) { for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { int n = 0; for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) if (i || j) n += a[(y + j + H) % H][(x + i + W) % W]; b[y][x] = n == 3 || (n == 2 && a[y][x]); } }
static void show(const Grid g) { for (int y = 0; y < H; y++) { char l[W + 1]; for (int x = 0; x < W; x++) l[x] = g[y][x] ? '#' : '.'; l[W] = 0; puts(l); } }
typedef struct { int *a; int n, room; int (*less)(int, int); } Heap;
static int lt(int a, int b) { return a < b; } static int gt(int a, int b) { return a > b; }
static void push(Heap *h, int v) { if (h->n == h->room) h->a = realloc(h->a, sizeof(int) * (h->room = h->room ? h->room * 2 : 2)); int i = h->n++; while (i && h->less(v, h->a[(i - 1) / 2])) { h->a[i] = h->a[(i - 1) / 2]; i = (i - 1) / 2; } h->a[i] = v; }
static int pop(Heap *h) { int r = h->a[0], v = h->a[--h->n], i = 0, c; while ((c = 2 * i + 1) < h->n) { if (c + 1 < h->n && h->less(h->a[c + 1], h->a[c])) c++; if (!h->less(h->a[c], v)) break; h->a[i] = h->a[c]; i = c; } h->a[i] = v; return r; }
static int sumOf(int n, ...) { va_list v, w; va_start(v, n); va_copy(w, v); int s = 0; for (int i = 0; i < n; i++) s += va_arg(v, int); for (int i = 0; i < n; i++) s *= va_arg(w, int) ? 1 : -1; va_end(w); va_end(v); return s; }
@interface NSString (Join) + (NSString *)joined:(NSString *)first, ... NS_REQUIRES_NIL_TERMINATION; @end
@implementation NSString (Join) + (NSString *)joined:(NSString *)first, ... { NSMutableArray *a = [NSMutableArray array]; va_list v; va_start(v, first); for (NSString *s = first; s; s = va_arg(v, NSString *)) [a addObject:s]; va_end(v); return [a componentsJoinedByString:@"~"]; } @end
static NSString *solve(const char **m, int rows) {
  int cols = (int)strlen(m[0]), from[128], q[128], head = 0, tail = 0, goal = -1; for (int i = 0; i < 128; i++) from[i] = -1;
  for (int i = 0; i < rows * cols; i++) if (m[i / cols][i % cols] == 'S') { q[tail++] = i; from[i] = i; }
  static const int dx[] = {0, 1, 0, -1}, dy[] = {-1, 0, 1, 0}; 
  while (head < tail) { int p = q[head++]; if (m[p / cols][p % cols] == 'E') { goal = p; break; } for (int d = 0; d < 4; d++) { int y = p / cols + dy[d], x = p % cols + dx[d]; if (y < 0 || x < 0 || y >= rows || x >= cols || m[y][x] == '#' || from[y * cols + x] >= 0) continue; from[y * cols + x] = p; q[tail++] = y * cols + x; } }
  if (goal < 0) return @"no way"; NSMutableString *s = [NSMutableString string]; for (int p = goal; from[p] != p; p = from[p]) { int d = p - from[p]; [s insertString:d == 1 ? @"R" : d == -1 ? @"L" : d > 0 ? @"D" : @"U" atIndex:0]; } return s;
}
static unsigned next(void) { static unsigned s = 42; s = s * 1103515245u + 12345u; return (s >> 16) & 0x7fff; }
int main(void) {
  @autoreleasepool {
    Grid a = {[1] = {[2] = 1}, [2] = {[3] = 1}, [3] = {[1] = 1, 1, 1}}, b; for (int i = 0; i < 3; i++) { step(a, b); memcpy(a, b, sizeof a); } show(a);
    const char *m[] = {"S.#.....", ".##.###.", "....#E#.", ".##.###.", "........"}; printf("%s\n", solve(m, 5).UTF8String); m[4] = "...#...."; printf("%s\n", solve(m, 5).UTF8String); const char *n[] = {"S#E"}; printf("%s\n", solve(n, 1).UTF8String);
    int v[] = {5, 3, 8, 1, 9, 2, 7}; int (*f[2])(int, int) = {lt, gt}; for (int k = 0; k < 2; k++) { Heap h = {.less = f[k]}; for (size_t i = 0; i < sizeof v / sizeof *v; i++) push(&h, v[i]); while (h.n) printf("%d ", pop(&h)); free(h.a); } printf("\n");
    printf("%d %d %s\n", sumOf(3, 1, 2, 3), sumOf(2, 0, 5), [NSString joined:@"a", @"b", @"c", nil].UTF8String); for (int i = 0; i < 5; i++) printf("%u ", next()); printf("\n");
    char *p = strdup("k1=v1;k2=v2;;k3"), *s = NULL, *t = p; while ((s = strsep(&t, ";"))) { char *q = strchr(s, '='); if (q) { *q = 0; printf("[%s:%s]", s, q + 1); } else printf("[%s]", s); } printf("\n"); free(p);
    double x = 2; int i = 0; do { x = (x + 2 / x) / 2; } while (++i < 5); printf("%.12f %a %e %G %5.1f|%-8.3s|%+d|%05d|%x|%o|%c|%%\n", x, 1.0, 12345.678, 1e-10, 3.14159, "abcdef", 5, -42, 255u, 8u, 'z');
    uint8_t bits = 0; bits |= 1 << 3; bits ^= 0xff; bits &= (uint8_t)~(1 << 7); printf("%u %d %d\n", bits, __builtin_popcount(bits), (int8_t)(bits << 1)); switch (bits % 5) { case 0: printf("zero "); case 1 ... 3: printf("some "); break; default: printf("four "); } printf("\n");
  }
  return 0;
}
