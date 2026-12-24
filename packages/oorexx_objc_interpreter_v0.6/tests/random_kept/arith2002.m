#import <Foundation/Foundation.h>
int main() {
  float v0 = (2 > (3.0 ? 1000 : 1.25));
  printf("%.7g\n", v0);
  float v1 = v0;
  printf("%.7g\n", v1);
  NSInteger v2 = ((-1000) > (2 - 13));
  printf("%ld\n", v2);
  NSUInteger v3 = ((v2 / ((v2) | 1)) - v2);
  printf("%lu\n", v3);
  unsigned char v4 = (v3 + (v3 / ((v3) | 1)));
  printf("%d\n", v4);
  unsigned v5 = ((255 - 100) * (v4 - 100));
  printf("%u\n", v5);
  for (int i = 0; i < 5; i++) { v5 += 2; if ((v4 + v2)) break; }
  printf("%u\n", v5);
  v4 *= ((255 + v5) * (v5 - 1000));
  printf("%d\n", v4);
  v3 += (40L - ((long)v2));
  printf("%lu\n", v3);
  for (int i = 0; i < 5; i++) { v1 += 2; if ((3.0 + 0.5)) break; }
  printf("%.7g\n", v1);
  v4 = (((v2 << (v5 & 7)) + (v4 - v2)) + (-(v4 / ((255) | 1))));
  printf("%d\n", v4);
  v4 -= v2;
  printf("%d\n", v4);
  v0 = (((1 & 40L) - (v2 & v4)) + (1 + (v2 % ((v2) | 1))));
  printf("%.7g\n", v0);
  for (int i = 0; i < 5; i++) { v5 += i; if (v4) break; }
  printf("%u\n", v5);
  return 0;
}
