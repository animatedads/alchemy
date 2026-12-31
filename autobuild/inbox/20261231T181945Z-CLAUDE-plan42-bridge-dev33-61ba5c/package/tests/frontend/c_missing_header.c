/* Plan42 C front end 0.8: a file that misses a header.  After the missing
 * header libclang guesses: scale_it is "int scale_it()", my_t is int, and
 * the statement that declares z is dropped.  Everything a guess touches
 * must stay raw; main, which no guess touches, is lifted.
 * This file does not compile; it is parsed only. */
#include <stdio.h>
#include "plan42_no_such_header.h"

my_t g_total;
struct box { my_t inner; int n; };

double half(double x) { return scale_it(x) / 2; }
double again(double x) { return scale_it(x) / 4; }
int use(my_t v) { return v + 1; }
int tot(void) { return g_total + 1; }
int box_n(struct box *b) { return b->n; }
int loc(void) { my_t z = 3; return z / 2; }
int fine(int a) { return a * 2; }
int main(void) { double y = half(3.0); printf("%g %d\n", y, fine(4)); return 0; }
