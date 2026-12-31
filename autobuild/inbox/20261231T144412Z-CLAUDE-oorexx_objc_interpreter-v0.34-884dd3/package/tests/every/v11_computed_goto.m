#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
int run(const int *code) { static void *ops[] = { &&inc, &&dbl, &&dec, &&halt }; int acc = 1; goto *ops[*code++]; inc: acc++; goto *ops[*code++]; dbl: acc *= 2; goto *ops[*code++]; dec: acc--; goto *ops[*code++]; halt: return acc; }
int main(void) { int p[] = {0, 1, 1, 2, 0, 0, 3}; printf("%d\n", run(p)); return 0; }
