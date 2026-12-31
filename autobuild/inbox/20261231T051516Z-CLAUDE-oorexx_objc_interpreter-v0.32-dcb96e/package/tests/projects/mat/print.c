#include "mat.h"
#include <stdio.h>
static char tmp[128];
static void clear(void) { tmp[0] = '\0'; }
void mat_print(const char *label, const mat m) { clear(); int n = 0; for (int i = 0; i < N; i++) n += snprintf(tmp + n, sizeof tmp - n, "[%g %g %g]", m[i][0], m[i][1], m[i][2]); printf("%s: %s\n", label, tmp); }
