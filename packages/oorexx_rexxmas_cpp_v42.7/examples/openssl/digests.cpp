#include <openssl/sha.h>
#include <openssl/md5.h>
#include <cstdio>
#include <cstring>
#include <string>
#include <iostream>
static void hex(const unsigned char* p, int n){ for (int i = 0; i < n; ++i) printf("%02x", p[i]); printf("\n"); }
int main(){
  const char* msg = "abc"; unsigned char md[SHA256_DIGEST_LENGTH];
  SHA256(reinterpret_cast<const unsigned char*>(msg), std::strlen(msg), md); hex(md, SHA256_DIGEST_LENGTH);
  std::string s = "The quick brown fox jumps over the lazy dog"; unsigned char big[SHA512_DIGEST_LENGTH];
  SHA512(reinterpret_cast<const unsigned char*>(s.data()), s.size(), big); hex(big, SHA512_DIGEST_LENGTH);
  unsigned char m5[MD5_DIGEST_LENGTH]; unsigned char raw[3] = {'a', 'b', 'c'}; unsigned char* back = MD5(raw, 3, m5); hex(back, MD5_DIGEST_LENGTH);
  unsigned char empty[SHA256_DIGEST_LENGTH]; SHA256(raw, 0, empty); hex(empty, 4); std::cout << (back == m5) << '\n';
}
