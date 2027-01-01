/* talk.c - a program that reads the keyboard, line after line, for CALL QP2TERM.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * Build: python3 -m ziglang cc -target powerpc64-linux-musl -mcpu=ppc64-altivec -Oz -s -static -o talk talk.c   (ppc64-altivec: without the vector unit) */
#include <stdio.h>
#include <string.h>
int main(int argc, char **argv) {
    char line[100]; int n = 0, sum = 0, v;
    printf("name? "); fflush(stdout);
    if (!fgets(line, sizeof line, stdin)) { printf("\nnobody\n"); return 3; }
    line[strcspn(line, "\n")] = 0;
    printf("hello %s, numbers please\n", line); fflush(stdout);
    while (fgets(line, sizeof line, stdin)) {
        if (strncmp(line, "bye", 3) == 0) { printf("bye after %d, sum %d\n", n, sum); return 0; }
        if (sscanf(line, "%d", &v) == 1) { n++; sum += v; printf("%d: sum %d\n", n, sum); }
        else printf("no number: %s", line);
        fflush(stdout);
    }
    printf("end of input after %d, sum %d\n", n, sum);
    return 4;
}
