#import <Foundation/Foundation.h>
int main() {
  double v0 = (('a' << (100 & 7)) - (0.1 ? 1 : 1e3));
  printf("%.15g\n", v0);
  unsigned char v1 = ((0 * 1000) ^ 13);
  printf("%d\n", v1);
  unsigned v2 = v1;
  printf("%u\n", v2);
  unsigned v3 = ((v1 << (v2 & 7)) | (v2 <= v2));
  printf("%u\n", v3);
  unsigned char v4 = ((1000 - v3) - (v1 ? v3 : v2));
  printf("%d\n", v4);
  float v5 = ((v2 + v2) * (v3 && 13));
  printf("%.7g\n", v5);
  for (int i = 0; i < 1; i++) { v3 += 2; if ((1000 != v4)) break; }
  printf("%u\n", v3);
  v2 = v4;
  printf("%u\n", v2);
  v1 = 'a';
  printf("%d\n", v1);
  v5 = ((((int)v1) & ((unsigned)13)) ^ ((100 | 0) + ('a' ? v4 : v1)));
  printf("%.7g\n", v5);
  for (int i = 0; i < 2; i++) { v5 += i; if ((v4 | 3u)) break; }
  printf("%.7g\n", v5);
  v0--;
  printf("%.15g\n", v0);
  for (int i = 0; i < 4; i++) { v2 += 1; if (v3) break; }
  printf("%u\n", v2);
  if (((v2 + 'a') / (((100 - 1)) | 1))) v4 = ((13 ? v1 : v4) && ((unsigned char)255)); else v4 = (0 ^ v1);
  printf("%d\n", v4);
  return 0;
}
