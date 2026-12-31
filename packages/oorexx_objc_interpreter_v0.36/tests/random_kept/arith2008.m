#import <Foundation/Foundation.h>
int main() {
  double v0 = ('a' - (5UL + 5UL));
  printf("%.15g\n", v0);
  char v1 = 40L;
  printf("%d\n", v1);
  long v2 = ((3u + v1) << ((v1 + v1) & 7));
  printf("%ld\n", v2);
  short v3 = ((3u + 'a') - (v1 & v1));
  printf("%d\n", v3);
  unsigned char v4 = 7;
  printf("%d\n", v4);
  NSInteger v5 = ((v2 + v3) < (v3 ? 'a' : v1));
  printf("%ld\n", v5);
  v3 = v1;
  printf("%d\n", v3);
  v0 = (v3 * ((5UL + v4) & v2));
  printf("%.15g\n", v0);
  for (int i = 0; i < 3; i++) { v0 += i; if ((3u * v3)) break; }
  printf("%.15g\n", v0);
  if (((v3 / ((2) | 1)) - (v2 + v1))) v5 = (((long)v1) - (v2 != v1)); else v5 = v4;
  printf("%ld\n", v5);
  v3 *= ((v2 * 255) / (((v3 + v1)) | 1));
  printf("%d\n", v3);
  v4 = (((v1 ? 1 : v3) + (3u % ((255) | 1))) ^ ((v2 + v4) == (v3 * v1)));
  printf("%d\n", v4);
  v5 += v5;
  printf("%ld\n", v5);
  for (int i = 0; i < 1; i++) { v2 += 1; if (v5) break; }
  printf("%ld\n", v2);
  return 0;
}
