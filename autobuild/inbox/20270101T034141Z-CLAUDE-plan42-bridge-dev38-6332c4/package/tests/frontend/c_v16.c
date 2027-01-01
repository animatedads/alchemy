/* Plan42 node specification 1.6, C front end 0.8: forward goto, switch with
 * fall-through and nested break, continue in a general for loop, a union
 * with record and pointer members.  The program gcc builds, its python3
 * lowering and its ooRexx lowering must print the same lines. */
#include <stdio.h>
#include <stdlib.h>

struct pair { int a; int b; };

union value {
    struct pair pair;
    int *ptr;
    int n;
};

struct item {
    int kind;                 /* 0: number, 1: pair, 2: pointer */
    union value v;
};

/* goto out: the cleanup idiom */
static int checked_sum(int *xs, int n, int limit)
{
    int total = 0;
    int rc = -1;
    int i;
    if (xs == NULL)
        goto out;
    for (i = 0; i < n; i++) {
        if (xs[i] < 0)
            goto out;                 /* out of the loop and the function body */
        total += xs[i];
        if (total > limit)
            goto capped;
    }
    rc = total;
    goto out;
capped:
    rc = limit;
out:
    return rc;
}

/* fall-through, a break nested in an if, default last */
static int classify(int c, int strict)
{
    int score = 0;
    switch (c) {
    case 1:
        score += 1;
        /* falls through */
    case 2:
        score += 10;
        if (strict)
            break;
        score += 100;
        /* falls through */
    case 3:
        score += 1000;
        break;
    case 7:
    case 8:
        score = 78;
        break;
    default:
        score = -1;
    }
    return score;
}

/* continue must still run the step; the limit changes in the body */
static int skip_odd(int n)
{
    int total = 0;
    int i;
    int j;
    for (i = 0, j = n; i < j; i++, j--) {
        if (i % 2 == 1)
            continue;
        total += i * 10 + j;
    }
    return total;
}

/* a switch inside a loop: break leaves the switch, continue the loop pass */
static int mixed(int n)
{
    int total = 0;
    int i;
    for (i = 0; i < n; i++) {
        switch (i % 4) {
        case 0:
            continue;
        case 1:
            total += 1;
            break;
        case 2:
            total += 2;
            /* falls through */
        default:
            total += 5;
        }
        total += 100;
    }
    return total;
}

static int item_value(struct item *it)
{
    switch (it->kind) {
    case 1:
        return it->v.pair.a * it->v.pair.b;
    case 2:
        return *it->v.ptr;
    default:
        return it->v.n;
    }
}

int main(void)
{
    int xs[5] = {3, 4, 5, 6, 7};
    int ys[3] = {1, -2, 3};
    struct item items[3];
    int seven = 7;
    int i;

    printf("%d\n", checked_sum(xs, 5, 100));
    printf("%d\n", checked_sum(xs, 5, 10));
    printf("%d\n", checked_sum(ys, 3, 100));
    printf("%d\n", checked_sum(NULL, 0, 100));
    for (i = 0; i < 10; i++)
        printf("%d %d\n", classify(i, 0), classify(i, 1));
    printf("%d\n", skip_odd(9));
    printf("%d\n", mixed(9));

    items[0].kind = 0;
    items[0].v.n = 42;
    items[1].kind = 1;
    items[1].v.pair.a = 6;
    items[1].v.pair.b = 7;
    items[2].kind = 2;
    items[2].v.ptr = &seven;
    for (i = 0; i < 3; i++)
        printf("%d\n", item_value(&items[i]));
    items[0] = items[1];                  /* a union is copied with its live member */
    items[1].v.pair.a = 100;
    printf("%d %d\n", item_value(&items[0]), item_value(&items[1]));
    return 0;
}
