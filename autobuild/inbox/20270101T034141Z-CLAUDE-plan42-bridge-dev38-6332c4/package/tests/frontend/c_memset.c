/* Plan42 dev31 fixture (25 Dec 2026): memset(&x, 0, sizeof x) as the zero
 * value, and sizeof written by a macro in another file (libyaml EVENT_INIT).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
 * Every line printed must be the line the program gcc builds prints. */
#include <stdio.h>
#include <string.h>
struct event { int type; int value; double weight; struct event *next; char tag[4]; };
#include "c_memset.h"
int main(void) {
    struct event a, b;
    int arr[5] = {1, 2, 3, 4, 5};
    struct event *p = &b;
    a.weight = 2.5; a.next = &b; a.tag[0] = 'q';
    EVENT_INIT(a, 3, 9);
    memset(arr, 0, sizeof arr);
    b.type = 7;
    memset(p, 0, sizeof *p);
    printf("%d %d %d %d %d\n", a.type, a.value, (int)a.weight, a.next == NULL, a.tag[0]);
    printf("%d %d %d\n", arr[0], arr[4], b.type);
    printf("%d %d\n", (int)SIZE_OF(struct event), (int)SIZE_OF(arr));
    return 0;
}
