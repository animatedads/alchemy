#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#import <Foundation/Foundation.h>
int main(void) { char l[80]; FILE *f = popen("echo one; echo two", "r"); if (!f) return 1; while (fgets(l, sizeof l, f)) printf("<%s>", strtok(l, "\n")); int s = pclose(f); printf(" %d\n", s); f = popen("exit 3", "r"); s = pclose(f); printf("%d %d\n", WIFEXITED(s), WEXITSTATUS(s)); fflush(stdout); f = popen("sort", "w"); fputs("z\ny\n", f); fprintf(f, "%s\n", "x"); printf("%d\n", pclose(f)); s = system("exit 4"); printf("%d\n", WEXITSTATUS(s)); fflush(stdout); s = system("echo from system"); printf("%d %d\n", s, system(NULL) != 0); return 0; }
