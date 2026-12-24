#import <Foundation/Foundation.h>
int main() {
  char v0 = (((int)1000) * (5UL | 5UL));
  printf("%d\n", v0);
  unsigned char v1 = ((7 + v0) * (3u & v0));
  printf("%d\n", v1);
  long v2 = ((v0 % ((v0) | 1)) | (v0 - 255));
  printf("%ld\n", v2);
  NSInteger v3 = v2;
  printf("%ld\n", v3);
  NSInteger v4 = ((v0 || v3) / (((1 & v1)) | 1));
  printf("%ld\n", v4);
  int v5 = v1;
  printf("%d\n", v5);
  for (int i = 0; i < 5; i++) { v1 += 2; if (v1) break; }
  printf("%d\n", v1);
  v3 += v4;
  printf("%ld\n", v3);
  v4 = v3;
  printf("%ld\n", v4);
  v2--;
  printf("%ld\n", v2);
  if (3u) v4 = v5; else v4 = (v3 + 1);
  printf("%ld\n", v4);
  for (int i = 0; i < 1; i++) { v4 += 1; if ((v1 && v5)) break; }
  printf("%ld\n", v4);
  if (((long)3u)) v3 = ((7 * v5) / ((v1) | 1)); else v3 = (v2 > v5);
  printf("%ld\n", v3);
  for (int i = 0; i < 5; i++) { v0 += i; if ((v0 - v0)) break; }
  printf("%d\n", v0);
  return 0;
}
