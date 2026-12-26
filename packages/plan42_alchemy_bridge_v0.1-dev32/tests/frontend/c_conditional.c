/* Plan42 dev32 fixture (25 Dec 2026): x = A ? B : C and A ? B : C as
 * statements when a branch has effects (dtoa, musl shgetc/shunget), a
 * conditional assignment inside a loop condition, and (void)e statements
 * (BUG-058).  Architecture: Tom Dyer.  Code: Claude (Opus 5.5),
 * plan42-harvest chat.  Every line printed must be what gcc prints. */
#include <stdio.h>
struct rd { const unsigned char *rpos, *shend; long shlim; int extra; };
static int refill(struct rd *f) { f->extra++; return -1; }
static void note(int v) { printf("note %d\n", v); }
#define shgetc(f) (((f)->rpos != (f)->shend) ? *(f)->rpos++ : refill(f))
#define shunget(f) ((f)->shlim>=0 ? (void)(f)->rpos-- : (void)0)
int main(void) {
    unsigned long buf[4] = {11, 22, 33, 44};
    unsigned long *xa0 = buf, *xa = buf + 3, w, y, z;
    w = xa > xa0 ? *--xa : 0;
    y = xa > xa0 ? *--xa : 0;
    z = xa > xa0 ? *--xa : 0;
    printf("%lu %lu %lu %d\n", w, y, z, (int)(xa - buf));
    w = xa > xa0 ? *--xa : 0;
    printf("%lu %d\n", w, (int)(xa - buf));
    int i = 0, j = 5, k;
    k = i < 3 ? i++ : j--;
    k = i > 0 ? (j += 2) : i;
    printf("%d %d %d\n", i, j, k);
    int v = 5, a[3] = {1, 2, 3}, *p = a;
    (void)v--;
    (void)p++;
    (void)(v += 2);
    printf("%d %d\n", v, *p);
    const unsigned char text[] = "xyz";
    struct rd r = {text, text + 3, 0, 0};
    int c, x;
    c = shgetc(&r); c = shgetc(&r); shunget(&r); c = shgetc(&r);
    printf("%c %d\n", c, (int)(r.rpos - text));
    r.shlim = -1; shunget(&r);
    printf("%d\n", (int)(r.rpos - text));
    for (x = 0; (c = shgetc(&r)) >= 0; ) x++;
    printf("%d %d\n", x, r.extra);
    x = 3;
    x > 2 ? note(x) : note(-x);
    x < 2 ? note(x) : (void)0;
    (void)x;
    x ? (void)x++ : (void)x--;
    printf("%d\n", x);
    return 0;
}
