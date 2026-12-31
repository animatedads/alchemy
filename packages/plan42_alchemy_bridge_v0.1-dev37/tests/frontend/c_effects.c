/* Plan42 dev29 fixture (24 Dec 2026): assignment and ++/-- inside an
 * expression to places that are not local scalars, and a hoisted increment
 * on a block-scope variable that shadows an outer one.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
 * Every line printed must be the line the program gcc builds prints. */
#include <stdio.h>
#include <stddef.h>

struct node { struct node *next, *prev; int v; int count; };

static int g = 10;
static int calls = 0;

static int setv(struct node *o, int x) { return o->v = x; }

static struct node *make(struct node *pool, int i) { calls++; pool[i].v = i; return &pool[i]; }

int main(void) {
    struct node pool[4];
    struct node a, b;
    int arr[3] = {4, 5, 6};
    int i = 1;
    a.next = b.prev = NULL;
    a.count = 0;
    struct node *p = &a;
    struct node *q = p->next = make(pool, 2);
    int old = p->count++;
    int now = ++p->count;
    int t = g++ + 1;
    int x = arr[i]++ * 2;
    int y = setv(&b, 7);
    int z = 1;
    {
        int z = 5;
        int w = z++ + 10;
        printf("%d %d\n", w, z);
    }
    printf("%d %d\n", a.next == q, b.prev == NULL);
    printf("%d %d %d %d %d\n", old, now, p->count, t, g);
    printf("%d %d %d %d %d\n", x, arr[1], y, b.v, z);
    printf("%d %d\n", q->v, calls);
    return 0;
}
