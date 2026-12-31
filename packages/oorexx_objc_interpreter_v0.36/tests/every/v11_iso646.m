#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#include <iso646.h>
#include <complex.h>
#include <tgmath.h>
#include <float.h>
%:define ZED 1
int main(void) <% int a<:3:> = <%1, 2, 3%>; printf("%d %d\n", a<:1:>, ZED); if (a[0] and not 0 or 0) puts("and");  printf("%.3f\n", sqrt(2.0f)); printf("%d %g\n", DBL_DIG, FLT_EPSILON); return 0; %>
