#include <stdio.h>
#include <string.h>
#include <openssl/sha.h>

unsigned char good[32];

int same(unsigned char *a, unsigned char *b) {
  return memcmp(a, b, 32) == 0;
}

int main(void) {
  unsigned char now[32];
  SHA256((unsigned char *)"hello", 5, good);
  SHA256((unsigned char *)"hello", 5, now);
  printf("%d\n", same(good, now));
  return now[0];
}
