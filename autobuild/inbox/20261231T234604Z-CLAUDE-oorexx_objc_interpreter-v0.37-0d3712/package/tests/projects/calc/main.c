#include <stdio.h>
#include "eval.h"
#include "token.h"
int main(void) {
  static const char *tests[] = { "1 + 2 * 3", "(1+2)*3/4", "2*(3-(4-5))", "8/2/2", "1/0", "3 $ 4", "(1", "1)", "", ".5*.5" };
  for (size_t i = 0; i < sizeof tests / sizeof *tests; i++) { double v; eval_error e = {-1, NULL}; if (evaluate(tests[i], &v, &e)) printf("%-12s = %g\n", tests[i], v); else printf("%-12s : %s at %d\n", tests[i], e.why, e.at); }
  printf("%s %s %d\n", token_name(T_MUL), token_name(T_COUNT), token_level(T_DIV)); return 0;
}
