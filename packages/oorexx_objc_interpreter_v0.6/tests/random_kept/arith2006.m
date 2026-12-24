#import <Foundation/Foundation.h>
int main() {
  NSInteger v0 = ((0 % (('a') | 1)) + (5UL + 7));
  printf("%ld\n", v0);
  unsigned long v1 = ((v0 % ((v0) | 1)) * (v0 + v0));
  printf("%lu\n", v1);
  long v2 = (v1 / (((v0 / ((v1) | 1))) | 1));
  printf("%ld\n", v2);
  unsigned char v3 = (7 * (v1 ^ 1));
  printf("%d\n", v3);
  NSInteger v4 = ((int)(v2 ? v3 : v1));
  printf("%ld\n", v4);
  NSUInteger v5 = ((40L * v0) * (v3 | v1));
  printf("%lu\n", v5);
  v2 *= ((~2) >= 13);
  printf("%ld\n", v2);
  v2 = (((v3 - v2) & (v2 + 1000)) * (v2 + (v2 != 7)));
  printf("%ld\n", v2);
  if (((v5 * 5UL) ^ (255 > v5))) v2 = v5; else v2 = (v2 || v4);
  printf("%ld\n", v2);
  v3--;
  printf("%d\n", v3);
  v5 = (((v0 | v3) + (v0 >> (v0 & 7))) + (~(v4 - 40L)));
  printf("%lu\n", v5);
  if (((v5 && v5) / (((2 ? 'a' : v0)) | 1))) v1 = ((v5 - v2) - (v2 * v3)); else v1 = (v5 ^ v4);
  printf("%lu\n", v1);
  for (int i = 0; i < 5; i++) { v2 += 2; if (v2) break; }
  printf("%ld\n", v2);
  for (int i = 0; i < 3; i++) { v4 += 2; if ((~v4)) break; }
  printf("%ld\n", v4);
  return 0;
}
