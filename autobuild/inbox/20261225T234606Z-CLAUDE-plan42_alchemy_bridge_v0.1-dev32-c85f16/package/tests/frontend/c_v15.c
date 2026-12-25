/* Fixture for the Plan42 1.5 nodes and the loop rules of c2plan42 0.7 (dev20).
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

struct node {
    int value;
    struct node *next;
};

static struct node *push(struct node *head, int value)
{
    struct node *n = malloc(sizeof(struct node));
    n->value = value;
    n->next = head;
    return n;
}

static int total(const struct node *head)
{
    int sum = 0;
    const struct node *p;
    for (p = head; p != NULL; p = p->next)
        sum += p->value;
    return sum;
}

static void release(struct node *head)
{
    while (head != NULL) {
        struct node *next = head->next;
        free(head);
        head = next;
    }
}

static const char *kind(int code)
{
    switch (code) {
    case 1:
        return "one";
    case 2:
    case 3:
        return "two or three";
    default:
        return "other";
    }
}

static int score(int code, int base)
{
    int result = base;
    switch (code + 1) {
    case 2:
        result += 10;
        break;
    case 5: {
        int twice = base * 2;
        result = twice;
        break;
    }
    default:
        result = -1;
    }
    return result;
}

static int find(const int *data, int n, int wanted)
{
    int i;
    for (i = 0; i < n; i++)
        if (data[i] == wanted)
            break;
    if (i == n)
        return -1;
    return i;
}

static int count_until(const int *data, int n, int stop)
{
    int i;
    for (i = 0; i < n; i++) {
        if (data[i] == stop)
            n = i;                      /* the limit changes inside the loop */
    }
    return i;
}

static int after_loop(int n)
{
    int i;
    for (i = 0; i < n; i++) {
    }
    return i;                           /* the value the loop leaves */
}

static int next_value(int *state)
{
    *state = *state - 3;
    return *state;
}

int main(void)
{
    int data[6] = {4, 8, 15, 16, 23, 42};
    int copy[6];
    int *src = data;
    int *dst = copy;
    int *block;
    struct node *list = NULL;
    int i, j, n, v, state;

    for (i = 1; i <= 4; i++)
        list = push(list, i * 10);
    printf("%d\n", total(list));
    printf("%d\n", list->value);
    release(list);

    block = calloc(4, sizeof(int));
    for (i = 0; i < 4; i++)
        block[i] = i * i;
    block[1] += 100;
    printf("%d %d %d %d\n", block[0], block[1], block[2], block[3]);
    free(block);

    puts(kind(1));
    puts(kind(3));
    puts(kind(9));
    printf("%d %d %d\n", score(1, 5), score(4, 5), score(7, 5));

    printf("%d %d\n", find(data, 6, 16), find(data, 6, 5));
    printf("%d\n", count_until(data, 6, 15));
    printf("%d %d\n", after_loop(3), after_loop(0));

    for (i = 0, j = 5; i < j; i++, j--)
        printf("%d %d\n", data[i], data[j]);

    n = 0;
    for (;;) {
        n += 2;
        if (n > 6)
            break;
    }
    printf("%d\n", n);

    n = 6;
    while (n-- > 0)
        *dst++ = *src++;
    printf("%d %d %d\n", copy[0], copy[5], n);

    i = 0;
    v = data[i++];
    v += data[i++];
    printf("%d %d\n", v, i);

    state = 10;
    n = 0;
    while ((v = next_value(&state)) > 0)
        n += v;
    printf("%d %d\n", n, v);

    if ((v = find(data, 6, 23)) >= 0)
        printf("found at %d\n", v);

    n = 0;
    i = 0;
    do {
        i++;
        if (i == 2)
            continue;
        n += i;
    } while (i < 4);
    printf("%d\n", n);

    n = 10;
    do {
        n++;
    } while (n < 5);
    printf("%d\n", n);
    return 0;
}
