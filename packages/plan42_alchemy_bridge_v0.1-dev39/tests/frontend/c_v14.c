/* Fixture for the Plan42 1.4 nodes the C front end lifts (dev19).
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 22 Dec 2026.  MIT licence.
 *
 * The test compiles this file with the host C compiler, lifts it with
 * c2plan42, lowers the lift to python3 and ooRexx, and requires all three
 * programs to print the same lines.  Every statement must lift without a
 * raw fallback.
 */
#include <stdio.h>
#include <stdlib.h>

struct point {
    int x;
    int y;
};

typedef struct {
    struct point corner;
    int tags[3];
    struct point *link;
} box;

static void swap(int *a, int *b)
{
    int t = *a;
    *a = *b;
    *b = t;
}

static int sum(const int *p, int n)
{
    int total = 0;
    const int *end = p + n;
    while (p < end) {
        total += *p;
        p++;
    }
    return total;
}

static void fill(int *out, int n, int value)
{
    int i;
    for (i = 0; i < n; i++)
        out[i] = value + i;
}

static struct point moved(struct point p, int dx)
{
    p.x += dx;
    return p;
}

static void grow(struct point *p)
{
    p->x *= 2;
    p->y *= 2;
}

static int twice(int n) { return n * 2; }
static int square(int n) { return n * n; }

static int apply(int (*f)(int), int v)
{
    return f(v);
}

static unsigned int checksum(const int *data, int n)
{
    unsigned int h = 2166136261u;
    int i;
    for (i = 0; i < n; i++) {
        h ^= (unsigned int)data[i];
        h *= 16777619u;
    }
    return h;
}

int main(void)
{
    int x = 1, y = 2;
    int nums[5] = {10, 20, 30};
    int *q = &nums[1];
    struct point a = {1, 2};
    struct point b = a;
    struct point *pa = &a;
    box bx = {{5, 6}, {7}, NULL};
    box copy;
    unsigned char small = 250;
    unsigned int big = 4000000000u;
    int flags = 0x0f;
    int (*op)(int) = twice;

    swap(&x, &y);
    printf("%d %d\n", x, y);

    printf("%d\n", sum(nums, 5));
    *q = 21;
    q += 2;
    *q = 40;
    printf("%d %d %d\n", nums[1], nums[3], nums[4]);
    printf("%d\n", (int)(q - nums));
    if (q != NULL && q > nums)
        puts("q is inside nums");
    fill(nums + 1, 3, 100);
    printf("%d %d %d %d\n", nums[0], nums[1], nums[2], nums[3]);

    b.x = 9;
    printf("%d %d\n", a.x, b.x);
    pa->y = 7;
    grow(pa);
    printf("%d %d\n", a.x, a.y);
    b = moved(a, 10);
    printf("%d %d\n", a.x, b.x);

    copy = bx;
    copy.corner.x = 50;
    copy.tags[0] = 70;
    bx.link = &a;
    printf("%d %d %d %d %d\n", bx.corner.x, copy.corner.x, bx.tags[0], copy.tags[0], bx.tags[2]);
    if (copy.link == NULL)
        puts("copy has no link");
    printf("%d\n", bx.link->x);

    small += 10;
    big += 500000000u;
    printf("%u %u\n", (unsigned int)small, big);
    flags |= 1 << 6;
    flags &= ~0x03;
    printf("%d %d %d\n", flags, flags >> 2, flags ^ 0xff);
    printf("%d %d %d %d\n", -7 / 2, -7 % 2, 7 / -2, 7 % -2);
    printf("%u\n", checksum(nums, 5));

    printf("%d %d\n", apply(op, 21), apply(square, 5));
    op = square;
    printf("%d\n", op(6));
    printf("%d\n", (int)(sizeof(nums) / sizeof(nums[0])));
    printf("%d\n", abs(-12));
    return 0;
}
