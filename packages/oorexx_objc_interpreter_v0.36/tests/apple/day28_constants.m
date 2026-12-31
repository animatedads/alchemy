#include <stdio.h>
int main(void) { _Static_assert(0u - 1 > 0, "a"); _Static_assert(sizeof(int) - 5 > 0, "b"); int a[(0u - 1 > 0) + 1]; static int k = (0u - 1) / 2 > 5; enum { X = (0u - 1) / 2 }; printf("%zu %d %d\n", sizeof a, k, X); switch (3) { case (0u - 1 > 0) + 2: puts("yes"); break; default: puts("no"); } return 0; }
