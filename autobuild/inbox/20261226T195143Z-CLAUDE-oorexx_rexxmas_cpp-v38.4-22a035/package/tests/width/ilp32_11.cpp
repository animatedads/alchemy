#include <iostream>
#include <type_traits>
int main(){
  { unsigned long long a = 9223372036854775807ULL; long long b = 7LL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483647u; int b = 24; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967294u; int b = 1; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1LL; int b = 1064135130; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967295UL; int b = (-3); auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1127880911LL; unsigned b = 4294967295u; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 255u; int b = 2; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2147483647LL; unsigned long b = 4294967294UL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; unsigned long b = 65536UL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 7u; unsigned long b = 2147483647UL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2UL; unsigned b = 2147483647u; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 0u; long long b = 1137713314LL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1UL; unsigned long long b = 18446744073709551615ULL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 839857752ULL; long long b = (-3LL); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 100; unsigned long b = 2147483648UL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-703109379LL); long b = (-3L); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1000000L; unsigned long long b = 9223372036854775807ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; int b = 28; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-2147483647); unsigned long long b = 4294967296ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1559153679ULL; unsigned long long b = 1691221966ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483647u; int b = 31; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1u; unsigned b = 1u; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1; long b = (-1L); auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1446262429ULL; long long b = 9223372036854775807LL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1644515528LL; unsigned long b = 2UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967294u; long long b = 255LL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 3u; unsigned long long b = 2147483648ULL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1759671978u; int b = 9; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2LL; int b = 65536; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1UL; int b = (-3); auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 589443567ULL; unsigned b = 65536u; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-100); unsigned b = 805394699u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2UL; int b = (-1); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1063774494UL; unsigned b = 4294967295u; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; long b = 7L; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1049800641L; unsigned b = 4294967294u; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1304598484); int b = 1790239698; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967296ULL; int b = 65536; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 3UL; unsigned b = 4294967294u; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2; long b = 3L; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 7L; int b = 65535; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 0UL; long b = 65535L; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 3u; int b = 7; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2147483647ULL; unsigned long b = 1143148234UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2147483647ULL; int b = 2147483646; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 9223372036854775807ULL; unsigned long long b = 4294967296ULL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 18446744073709551615ULL; unsigned b = 2147483647u; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 900445412ULL; unsigned long long b = 2147483648ULL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-3LL); long long b = 3LL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 642408635L; int b = 31; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-1703736049LL); unsigned long b = 4294967295UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 3L; unsigned long b = 0UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; unsigned b = 1264101675u; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 255u; unsigned long long b = 4294967295ULL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1216510277; unsigned long b = 1698332389UL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 996576940ULL; int b = 28; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 65535L; unsigned long long b = 2147483647ULL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2147483647UL; unsigned long long b = 7ULL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 18446744073709551615ULL; unsigned long b = 1894038023UL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; unsigned long b = 255UL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2147483647ULL; long long b = 4294967296LL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2UL; unsigned long b = 4294967295UL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-3L); long long b = 65536LL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2147483648ULL; int b = 0; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 9223372036854775807ULL; long long b = (-1631285534LL); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2147483647UL; unsigned long long b = 4294967296ULL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1); long b = (-100L); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1860030212; unsigned b = 65536u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 0u; unsigned long b = 255UL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1; long long b = 65536LL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1519482285); int b = 1; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 228129171u; int b = 2147483647; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; long b = 1L; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2147483647LL; long b = 1000000L; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967295UL; int b = 19; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967294u; int b = 2; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-100); unsigned long b = 1836283206UL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1262379800L; long long b = 100LL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-100L); int b = (-2); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-65536L); unsigned b = 1134943716u; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-1763131362L); long b = 1807062005L; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-212247361); unsigned long b = 1057202116UL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 4294967296LL; unsigned long b = 800835200UL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 435246965ULL; unsigned long b = 65536UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1465056188ULL; unsigned long b = 2147483648UL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 18446744073709551615ULL; long b = (-100L); auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-120680598LL); long b = (-1365067447L); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 3u; int b = 421800900; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 7; unsigned long long b = 255ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1; long long b = 4294967296LL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 65535L; long long b = 162496394LL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 7UL; unsigned long long b = 683119207ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2; long b = 65536L; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1256241704; unsigned long b = 1UL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-3); long b = 3L; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1u; int b = (-65536); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 65536; unsigned long b = 678662554UL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2147483647UL; long long b = 255LL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1315776032; unsigned long b = 3UL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1099511627776ULL; unsigned long b = 501120266UL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1866831106L; unsigned long b = 4294967294UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 0L; long long b = (-1LL); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 492429576LL; unsigned long long b = 0ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 9223372036854775807ULL; int b = 58; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 919654429; long b = 1537125163L; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 65536ULL; unsigned long b = 2147483648UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2147483646; long long b = (-65536LL); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2147483647L - 1); unsigned long b = 7UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 7u; int b = 16; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 742970042ULL; unsigned long b = 4294967294UL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1017637751; int b = (-1278340604); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 0ULL; int b = 34; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2147483646; long b = 2L; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2UL; int b = 3; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-697554480L); int b = 431004482; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 3ULL; unsigned b = 255u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1808313398L; long long b = (-1865124031LL); auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 3L; unsigned b = 2u; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2147483647L); unsigned b = 1u; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2UL; unsigned b = 2147483647u; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; int b = (-2); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 496844955L; long b = (-1L); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 0UL; unsigned b = 1779691984u; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1165465109u; int b = (-2147483647); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2147483647; long long b = (-4294967297LL); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 65536ULL; int b = 3; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 7UL; unsigned long b = 4294967294UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1809084985u; int b = 27; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 65536UL; int b = 14; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; unsigned long b = 622585962UL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 0L; int b = 1000000; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 161606525u; int b = 31; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 18446744073709551615ULL; int b = 63; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 65535L; unsigned long long b = 3ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2147483647L); long long b = (-1005640311LL); auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; long long b = 4294967296LL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 495611177UL; unsigned long long b = 659877597ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2147483647UL; int b = 26; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; int b = 1000000; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1; int b = 15; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2; int b = 2; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483647u; int b = 31; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 65536UL; long b = (-3L); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 2L; long b = 806625064L; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 255LL; int b = 4; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 457993185u; long b = (-65536L); auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 0u; unsigned long b = 199735073UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 510873246LL; int b = (-2147483647 - 1); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967296ULL; int b = 38; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 0u; unsigned long long b = 1032297903ULL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 511369555u; unsigned b = 1479933583u; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2147483646; unsigned long b = 132131129UL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2050565154LL; unsigned long long b = 539562391ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2; int b = 2; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 386785744LL; int b = 29; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1653303875u; int b = 17; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2147483647L - 1); unsigned b = 2008997049u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; int b = 65536; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2UL; unsigned long b = 7UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1583279992u; unsigned long b = 1602293317UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 3LL; unsigned long long b = 1940162878ULL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-65536L); long b = 1422420098L; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 845201333u; int b = 21; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 0L; int b = 255; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1000000LL; unsigned long b = 3UL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1u; long long b = 1099511627776LL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967295ULL; int b = 50; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 679154554LL; unsigned long long b = 2ULL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2147483647LL; unsigned long long b = 2ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967296ULL; unsigned long long b = 65536ULL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; unsigned b = 149235813u; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 543853836L; unsigned b = 0u; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 255; long b = (-1L); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-1370596485L); unsigned long long b = 2ULL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 100L; int b = 23; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 65535; unsigned b = 1772173258u; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1u; unsigned b = 2u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 536928625UL; unsigned b = 2147483647u; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1237793146LL; int b = 47; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2147483647L - 1); int b = (-100); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2147483647ULL; int b = (-1); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2LL; long b = (-1246016165L); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1715056862LL; long b = (-277261231L); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-866475632L); int b = 361155903; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 0u; long b = (-1L); auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483648u; long long b = (-912140884LL); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; int b = 8; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 3L; unsigned long long b = 1470025320ULL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1099511627776ULL; long b = 152336150L; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-1L); unsigned long b = 7UL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 563461180L; unsigned long b = 1049396991UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1699804572UL; unsigned long b = 7UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; unsigned long b = 65536UL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1L; long b = 65535L; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 7L; int b = 26; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 3; unsigned long b = 7UL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967294u; long b = 2L; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 7UL; unsigned b = 4294967294u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2ULL; long long b = (-4294967297LL); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-100); unsigned long b = 2UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 721627379L; unsigned long long b = 989095300ULL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1694488525ULL; int b = 1; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 418110832; unsigned long long b = 2147483647ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1922150469u; unsigned long b = 4294967295UL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; int b = 4; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; unsigned b = 137328033u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-761727024LL); unsigned b = 230653641u; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1603638809UL; long b = (-2L); auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-1LL); unsigned long long b = 0ULL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1428924836u; int b = 1494435777; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 570328146ULL; unsigned long b = 2147483648UL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1016379558); int b = 65536; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2147483647ULL; unsigned long b = 1155706595UL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2; unsigned long long b = 4294967296ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1668950800; unsigned b = 786812441u; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-65536L); unsigned long long b = 65536ULL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 630508830u; int b = 10; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-65536L); unsigned long long b = 1752408280ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 0; unsigned b = 7u; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-4294967297LL); unsigned long long b = 9223372036854775807ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 296121261UL; long b = 65535L; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 991296131u; int b = 2147483646; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 100L; unsigned long long b = 18446744073709551615ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483648u; long long b = 3LL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 909715546; int b = 23; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 949670399u; unsigned b = 65536u; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 100L; int b = (-65536); auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 65536; unsigned b = 528428134u; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 0UL; int b = (-1); auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 7u; int b = (-2); auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 65536ULL; long b = 1000000L; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-1LL); unsigned long long b = 2147483648ULL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-2147483647 - 1); unsigned long long b = 757421711ULL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1099511627776LL; int b = 14; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1578753755u; unsigned long b = 1298700392UL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 7LL; long b = 0L; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 443657067ULL; long b = 255L; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 65536ULL; unsigned long b = 1053387812UL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-9223372036854775807LL); int b = (-1); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; int b = 31; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967294ULL; long b = 1863512130L; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1874521151u; unsigned long long b = 2147483648ULL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 65536L; int b = 100; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2147483647L - 1); long long b = (-4294967297LL); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 9223372036854775807ULL; unsigned b = 0u; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 0ULL; unsigned b = 3u; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1758362379UL; int b = 9; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 255; long long b = (-174123033LL); auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 65536L; unsigned long b = 480960885UL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1713166930ULL; long b = 422798583L; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1UL; long long b = 2147483647LL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2047257431u; unsigned b = 2u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1401562335); int b = 65535; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1099511627776LL; unsigned long long b = 7ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; long long b = 1LL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-9223372036854775807LL); long b = 2147483647L; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 3u; unsigned b = 7u; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2147483647; int b = (-2147483647); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 4294967296LL; int b = 0; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2147483647UL; unsigned long long b = 9223372036854775807ULL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; long long b = (-9223372036854775807LL); auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-37864709L); unsigned long b = 1434561469UL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 4294967296LL; int b = (-3); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1575006378ULL; int b = 255; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 2L; long b = 100L; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1670175686); unsigned long b = 4294967294UL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 370519828; unsigned long long b = 18446744073709551615ULL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-2); int b = (-842789536); auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 0UL; unsigned long long b = 1140681983ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2ULL; long long b = 2147483646LL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-729341849LL); long b = 1302142900L; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967294u; unsigned b = 1066361931u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2147483647UL; unsigned b = 2u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1000000; long long b = 1099511627776LL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1446778353u; unsigned b = 1926408777u; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967295UL; int b = 27; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-9223372036854775807LL); unsigned long long b = 4294967294ULL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 0L; unsigned long long b = 4294967295ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 484545271LL; long long b = (-9223372036854775807LL); auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1783067029u; long b = 65535L; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2147483648ULL; unsigned long long b = 1036143901ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1410513099UL; long long b = 1913840166LL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 65536u; long b = 887135417L; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-1909481132L); unsigned b = 2u; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; unsigned b = 7u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 672444562; int b = 148961027; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 818002824UL; unsigned long long b = 4294967296ULL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1253626991ULL; unsigned b = 2147483647u; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1099511627776ULL; int b = 3; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 3LL; unsigned b = 7u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 4294967296LL; int b = 10; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 706329015L; unsigned long b = 3UL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-122570921LL); unsigned long b = 7UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-3); int b = 2147483647; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-65536L); unsigned b = 392809005u; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 2L; int b = 16; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967295UL; int b = (-2); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-2147483647LL); int b = 1000000; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1539313444UL; int b = 0; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 385864571UL; int b = 26; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
}
