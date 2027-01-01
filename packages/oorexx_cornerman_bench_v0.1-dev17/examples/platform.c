#include <stdio.h>
int main(void) {
  int x = 1;
  char c = 200;
  unsigned char *p = (unsigned char *)&x;
  printf("%d %d %d %d %d\n", (int)sizeof(long), (int)sizeof(char *), p[0], p[3], c > 0);
  return 0;
}
