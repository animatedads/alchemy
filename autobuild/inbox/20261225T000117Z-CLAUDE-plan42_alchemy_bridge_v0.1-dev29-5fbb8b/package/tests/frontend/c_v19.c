/* Plan42 node specification 1.9 fixture (dev25, 24 Dec 2026).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
 * Output to standard error, output without a line end, and exit from a
 * routine two calls deep: stdout, stderr and the exit status of each
 * target's lowering must be those of the program gcc builds. */
#include <stdio.h>
#include <stdlib.h>

static int checked = 0;

void stars(int n) {
    for (int i = 0; i < n; i++)
        putchar('*');
    putchar('\n');
}

void warn(const char *what, int code) {
    fprintf(stderr, "warning: %s (%d)\n", what, code);
}

void give_up(int code) {
    fprintf(stderr, "giving up with %d\n", code);
    exit(code);
}

void check(int v) {
    checked = checked + 1;
    if (v > 2)
        give_up(3);
    printf("checked %d;", v);
}

int main(void) {
    printf("a ");
    printf("b %d ", 7);
    printf("c\nd\n");
    stars(3);
    fputs("no line end", stdout);
    fputc('!', stdout);
    putchar('\n');
    fputs("to stderr\n", stderr);
    warn("low", 1);
    for (int i = 0; i < 5; i++)
        check(i);
    printf("never\n");
    return 0;
}
