#import <Foundation/Foundation.h>
int main() {
  NSUInteger v0 = ((40L == 7) > (13 + 255));
  printf("%lu\n", v0);
  short v1 = ((v0 * 5UL) < (40L < 3u));
  printf("%d\n", v1);
  unsigned v2 = v0;
  printf("%u\n", v2);
  double v3 = ((v2 / ((v0) | 1)) + (v2 - v2));
  printf("%.15g\n", v3);
  long v4 = 7;
  printf("%ld\n", v4);
  char v5 = ((100 * v1) - (v1 ? v2 : v4));
  printf("%d\n", v5);
  for (int i = 0; i < 5; i++) { v2 += i; if ((100 != v5)) break; }
  printf("%u\n", v2);
  if (((v2 + 40L) - (v5 * 7))) v5 = ((v4 >= v0) - (v0 >= v1)); else v5 = (0 * v2);
  printf("%d\n", v5);
  for (int i = 0; i < 3; i++) { v5 += 1; if ((v0 - v2)) break; }
  printf("%d\n", v5);
  v3 += ((v0 + 2) < ('a' | 100));
  printf("%.15g\n", v3);
  v0 = (((v5 + 100) == (1000 % ((v0) | 1))) / ((((!v5) * (v5 + v4))) | 1));
  printf("%lu\n", v0);
  v0 *= v0;
  printf("%lu\n", v0);
  v4 *= ((v5 ^ 1000) + (v5 >> (40L & 7)));
  printf("%ld\n", v4);
  v0 = (((v2 && v1) + ('a' ^ v2)) + 7);
  printf("%lu\n", v0);
  return 0;
}
