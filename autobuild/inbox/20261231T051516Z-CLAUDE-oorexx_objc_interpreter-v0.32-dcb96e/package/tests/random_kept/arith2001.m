#import <Foundation/Foundation.h>
int main() {
  unsigned char v0 = ((100 | 1) + 3u);
  printf("%d\n", v0);
  unsigned long v1 = ((3u && 0) % ((v0) | 1));
  printf("%lu\n", v1);
  double v2 = ((v0 != v1) / ((v1) | 1));
  printf("%.15g\n", v2);
  int v3 = ((1000 + v0) > (v0 >= v1));
  printf("%d\n", v3);
  unsigned long v4 = ((100 - v0) | (v3 > v1));
  printf("%lu\n", v4);
  unsigned char v5 = (v0 <= (v0 - v1));
  printf("%d\n", v5);
  for (int i = 0; i < 1; i++) { v3 += 2; if ((v1 == v1)) break; }
  printf("%d\n", v3);
  for (int i = 0; i < 1; i++) { v4 += 2; if ((40L + 100)) break; }
  printf("%lu\n", v4);
  for (int i = 0; i < 5; i++) { v5 += 2; if ((40L - v1)) break; }
  printf("%d\n", v5);
  if ((-(v0 ^ 1000))) v0 = ((2 - 'a') && (v1 * 0)); else v0 = (40L ? v5 : v1);
  printf("%d\n", v0);
  v1 += 'a';
  printf("%lu\n", v1);
  for (int i = 0; i < 1; i++) { v1 += 1; if ((v4 * 1000)) break; }
  printf("%lu\n", v1);
  for (int i = 0; i < 1; i++) { v5 += 1; if ((v4 >> (0 & 7))) break; }
  printf("%d\n", v5);
  for (int i = 0; i < 2; i++) { v2 += 1; if ((v1 / ((v3) | 1))) break; }
  printf("%.15g\n", v2);
  return 0;
}
