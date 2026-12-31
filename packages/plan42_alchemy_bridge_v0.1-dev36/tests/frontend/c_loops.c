/* Plan42 dev30 fixture (25 Dec 2026): loop conditions whose effects run on
 * every pass and only where C runs them (&&, ?: with 0, the comma
 * operator), as in jq's jv_array_foreach and jv_object_foreach macros, and
 * (void) casts in for steps, as in cJSON_Utils.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
 * Every line printed must be the line the program gcc builds prints. */
#include <stdio.h>
#include <stddef.h>

struct n { struct n *next; int v; };

static int calls = 0;
static int get(const int *a, int i) { return a[i] * 10; }
static int valid(int i, int n) { calls++; return i < n; }

#define each(a, n, i, x) \
    for (int once__ = 1; once__; once__ = 0) \
        for (i = 0; valid(i, n) ? (x = get(a, i), 1) : 0; i++)

int main(void) {
    int a[4] = {1, 2, 3, 4};
    int n = 4, sum = 0, x = 0, k;
    for (int i = 0; i < n ? (x = get(a, i), 1) : 0; i++) {
        if (x == 20)
            continue;
        sum += x;
    }
    printf("%d\n", sum);
    each(a, 3, k, x)
        printf("%d:%d ", k, x);
    printf("\n%d %d\n", calls, k);
    int i = 0, y = 0;
    while (i < n && (y = a[i], y < 3))
        i++;
    printf("%d %d\n", i, y);
    struct n c3 = {NULL, 3}, c2 = {&c3, 2}, c1 = {&c2, 1};
    struct n *p, *q;
    int count = 0;
    for ((void)(p = &c1), q = &c2; p != NULL && q != NULL; (void)(p = p->next), q = q->next)
        count += p->v * 10 + q->v;
    printf("%d\n", count);
    return 0;
}
