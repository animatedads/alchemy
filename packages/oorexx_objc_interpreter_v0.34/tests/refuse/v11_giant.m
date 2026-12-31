// expect MEMORY 4
#include <stdlib.h>
int main(void) {
  char *p = malloc(9000000); p[0] = 1; return p[0];
}
