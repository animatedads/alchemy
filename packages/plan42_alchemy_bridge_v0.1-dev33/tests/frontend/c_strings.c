/* Plan42 1.10 fixture (dev28, 24 Dec 2026): C strings as C has them.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
 * Every line printed must be the line the program gcc builds prints. */
#include <stdio.h>
#include <string.h>

struct person { char name[8]; int age; };

static const char *colours[] = {"red", "green", "blue"};

int length(const char *s) {
    int n = 0;
    while (s[n] != 0)
        n++;
    return n;
}

int find(const char *want) {
    for (int i = 0; i < 3; i++)
        if (strcmp(colours[i], want) == 0)
            return i;
    return -1;
}

const char *pick(int i) {
    if (i == 0)
        return "zero";
    return "other";
}

int main(void) {
    const char *s = "cd";
    char a[8] = "ab";
    char exact[2] = "xy";
    char b[4];
    struct person p = {"ann", 41};

    b[0] = 'h';
    b[1] = 'i';
    b[2] = 0;
    a[0] = 'X';
    printf("%s %s %s %d\n", s, a, b, a[1] == 'b');
    printf("%d %d %d\n", s[0] == 'c', s[1], exact[1]);
    printf("%d %d %d\n", length(s), length(a), length("hello"));
    printf("%d %d %d\n", find("green"), find("blue"), find("pink"));
    printf("%d %d %d %d\n", strcmp(s, "cd") == 0, strcmp(s, "ce") < 0, strcmp("b", "a") > 0, 0 != strcmp(a, "ab"));
    if (!strcmp(pick(0), "zero"))
        puts("pick 0");
    if (strcmp(pick(1), "zero"))
        puts(pick(1));
    puts(s + 1);
    printf("%s is %d\n", p.name, p.age);
    p.name[0] = 'A';
    puts(p.name);
    printf("%s|%d\n", "caf\xc3\xa9", length("caf\xc3\xa9"));
    fputs(colours[2], stdout);
    putchar('\n');
    return 0;
}
