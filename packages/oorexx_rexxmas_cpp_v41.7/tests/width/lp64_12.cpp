#include <iostream>
#include <type_traits>
int main(){
  { unsigned a = 2147483647u; int b = (-1393323359); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; unsigned b = 396216281u; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 794400363L; long long b = 724000729LL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-2147483647LL); long long b = (-100LL); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 7u; int b = 1044517367; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967294ULL; unsigned long long b = 1506767177ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2ULL; long long b = 2147483647LL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2147483647ULL; int b = 2147483646; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 100L; int b = (-1351262592); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1; long b = 1L; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1099511627776LL; unsigned long b = 4294967294UL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483647u; int b = 2147483647; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967294u; unsigned long long b = 975557977ULL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1000000L; long b = (-166403304L); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 9223372036854775807ULL; unsigned long long b = 4294967296ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; long b = (-100L); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1u; int b = 26; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 573453529L; unsigned b = 4294967294u; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 100LL; long long b = (-2147483648LL); auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1541504450); unsigned b = 2147483648u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1343471500u; unsigned long b = 1UL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 329598767ULL; int b = 45; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1034092083ULL; int b = (-254711684); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1u; long b = 1L; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; unsigned long b = 255UL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2ULL; unsigned b = 2147483647u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967296ULL; long long b = (-1342115517LL); auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 701234926L; unsigned long b = 269909763UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1L; unsigned long b = 2147483648UL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2147483647LL; unsigned long b = 1UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 3L; unsigned b = 3u; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1u; unsigned long b = 1268573748UL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-2); long long b = (-1838422200LL); auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2147483646; long b = 1446028631L; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 18446744073709551615ULL; long b = 883621220L; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1000000LL; int b = 2; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-320482818L); long b = (-1452631984L); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 65536u; unsigned b = 4294967294u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-292193306LL); unsigned b = 65536u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 274280598u; int b = 16; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 0L; unsigned long long b = 0ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 307013647; unsigned long long b = 4294967296ULL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2067574569ULL; unsigned b = 2147483647u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 9223372036854775807LL; int b = 53; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2147483647LL; unsigned b = 4294967294u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1L; int b = 65536; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967295UL; long b = 340249354L; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1359876250ULL; int b = (-3); auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 0u; int b = 23; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1000000; int b = 3; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 768355014ULL; int b = (-1); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 9223372036854775807ULL; unsigned long b = 0UL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 7u; long long b = 1984850821LL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; unsigned long b = 255UL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 3ULL; unsigned long long b = 4294967296ULL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1099511627776ULL; unsigned b = 1u; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-1LL); unsigned long b = 2UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 4294967296LL; unsigned long long b = 4294967294ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2L); int b = (-417821678); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 2147483646L; unsigned long b = 3UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-1926255335L); long long b = 4294967296LL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1314198642u; long b = 100L; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-4294967297LL); unsigned long long b = 1099511627776ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-2147483647 - 1); unsigned long b = 1UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 7; unsigned long b = 877534339UL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1u; int b = 16; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-1840066621LL); int b = 2147483646; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-3L); long long b = 1099511627776LL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 255; int b = 1000000; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967294UL; unsigned long long b = 1099511627776ULL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1; unsigned long b = 4294967294UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-2); unsigned long b = 4294967294UL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; unsigned long b = 2UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 0UL; unsigned long long b = 1753281272ULL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 9223372036854775807ULL; int b = 62; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1053014862ULL; unsigned long long b = 18446744073709551615ULL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 65536ULL; long b = (-100L); auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 0UL; unsigned long b = 952132040UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 255; long b = 588959973L; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967294u; long long b = 66615080LL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967296ULL; long long b = (-3LL); auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 7u; int b = 4; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2147483646; long long b = 1000000LL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2027718914L); unsigned b = 1958557952u; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 65535L; long b = 1311982922L; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1786844757L; long long b = 65536LL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-681285951); unsigned long long b = 177553069ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 3; unsigned long b = 2147483647UL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; int b = 1; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-40452826); unsigned b = 339151780u; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 7L; long long b = (-9223372036854775807LL); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967295UL; unsigned long long b = 9223372036854775807ULL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 65536ULL; unsigned b = 656389530u; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 3u; long b = 65536L; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 65536UL; unsigned long b = 2147483648UL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 282335892UL; unsigned b = 1912904097u; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-2147483647LL); unsigned long b = 255UL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 3UL; long b = (-1729466571L); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967296ULL; unsigned long b = 65536UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2UL; unsigned b = 65536u; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2LL; unsigned b = 65536u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 0UL; int b = (-100); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483648u; int b = 100; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 7ULL; unsigned b = 3u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 0; long long b = 9223372036854775807LL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 0L; int b = 211226499; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2147483648UL; int b = 1532882189; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 3ULL; int b = 371207087; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 636517080LL; unsigned b = 1930951347u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967294ULL; unsigned long b = 3UL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 845136179u; unsigned b = 2147483648u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 18446744073709551615ULL; long b = (-65536L); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; long long b = (-2147483647LL); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-2147483647 - 1); long long b = (-11098426LL); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967294u; unsigned long long b = 1099511627776ULL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 7UL; int b = 32; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 3L; unsigned b = 416070569u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-65536L); long long b = 1471826139LL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; long b = 2L; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 3; unsigned long long b = 1398403025ULL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 607002828UL; long b = 2147483647L; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 7UL; long long b = 100LL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1000000L; long long b = (-4294967297LL); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1793367262ULL; int b = 100; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1326148327); long long b = (-1070400265LL); auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 100LL; long long b = 9223372036854775807LL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 100LL; unsigned long long b = 2147483647ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2147483647UL; unsigned long b = 2065027817UL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 4294967296LL; unsigned long b = 822528311UL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1592308524u; unsigned long long b = 2147483647ULL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2ULL; unsigned long long b = 65536ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1099511627776ULL; int b = 17; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1658433720); long b = 1148714518L; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-1820124045LL); unsigned long long b = 1898035885ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 3LL; long long b = 100LL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483647u; int b = 100; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 92646128LL; long b = 0L; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 2147483647L; long long b = (-617359567LL); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 556029291; long long b = 2147483646LL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1u; long b = 100L; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-1269064542L); int b = (-2147483647); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 65536UL; unsigned b = 3u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1UL; int b = 2147483647; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483647u; int b = 23; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2147483648UL; int b = 8; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483647u; int b = 21; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; unsigned long b = 511479762UL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 18446744073709551615ULL; long long b = (-100LL); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 7u; long b = (-1182136645L); auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967294u; unsigned b = 3u; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2147483647LL; int b = 27; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-4294967297LL); long long b = (-9223372036854775807LL); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1000000; int b = 28; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 3L; int b = 37; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2147483647; unsigned b = 1459779933u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 0ULL; long b = 65535L; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2; long long b = (-275071978LL); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1925922744u; int b = 23; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 7ULL; int b = 258602212; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 3L; int b = 255; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 155578755ULL; unsigned b = 2u; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2147483647ULL; long long b = 827868170LL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 0L; unsigned b = 2147483648u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 958054210u; long b = 7L; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 7L; unsigned b = 2147483647u; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-2147483647LL); long b = 1000000L; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 561039741UL; int b = (-2); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 9223372036854775807ULL; unsigned b = 255u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1158499319ULL; unsigned long b = 1909514982UL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1000000L; unsigned long long b = 255ULL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1983844664u; int b = 31; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 0UL; int b = 7; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 65536UL; int b = 7; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1279766891ULL; int b = 14; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 162631245ULL; unsigned long long b = 255ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; long long b = (-9223372036854775807LL); auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 0; unsigned long b = 7UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1); long b = 255L; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 65536L; long long b = 1000000LL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1888116999u; unsigned long b = 7UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 7u; long b = (-1545824066L); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 18446744073709551615ULL; int b = 53; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 7L; int b = 61; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; long long b = (-1809340411LL); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1; unsigned long long b = 65536ULL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 100LL; unsigned long b = 3UL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967296ULL; unsigned b = 35794188u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 4294967296LL; long long b = (-2029830805LL); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1); long b = (-611205520L); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1000000; unsigned long long b = 4294967295ULL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 2L; int b = 1000000; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; unsigned long b = 1UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-65536L); int b = 7; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 65535LL; long b = (-1L); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1634631958UL; int b = 100; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1141097099ULL; unsigned long b = 4294967294UL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2L); unsigned long long b = 2147483648ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2L); int b = 1875769371; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2147483647ULL; unsigned long b = 255UL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 0L; long long b = (-730352962LL); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1272395002UL; long b = 717352311L; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 3u; unsigned long long b = 3ULL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967294ULL; long b = 255L; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1972004977ULL; long long b = 1475508744LL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 0; long long b = 1596360321LL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 100; int b = 255; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967296ULL; unsigned b = 4294967295u; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 7UL; unsigned long b = 2UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 9223372036854775807LL; unsigned long b = 2UL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1099511627776ULL; int b = (-3); auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 468417576UL; long long b = 1165822547LL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 255; long b = (-3L); auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1000000L; long b = (-2081921234L); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1); unsigned b = 65536u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 65536L; unsigned long b = 4294967294UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; int b = (-2147483647); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 18446744073709551615ULL; long b = (-3L); auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1921292843; int b = 1000000; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; int b = 1665553647; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; unsigned long long b = 2ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483648u; unsigned long long b = 4294967296ULL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-1625199807L); unsigned b = 7u; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967295ULL; long long b = (-100LL); auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 7u; int b = (-2147483647); auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1346119144); unsigned long long b = 1751205123ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1000000L; long b = (-65536L); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 255ULL; unsigned long b = 207794931UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 3u; unsigned long long b = 1520988019ULL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 0ULL; unsigned b = 3u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 255LL; int b = 558695029; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-3LL); long b = 1780238033L; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 65536LL; long long b = (-1460395557LL); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 2147483647L; int b = 2147483647; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483648u; int b = 3; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 0u; long b = 7L; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967295ULL; long long b = (-1LL); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1590791833u; unsigned long long b = 1806702894ULL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 3UL; int b = (-2); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 3LL; unsigned b = 140717862u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2LL; int b = 100; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 0u; unsigned b = 1299300129u; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 124102344UL; long b = 1205231555L; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 3; int b = 22; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 7; long long b = 65536LL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1347383468u; unsigned b = 4294967295u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 100; unsigned long long b = 65536ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1000000L; unsigned b = 2010177226u; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-3); unsigned b = 401399916u; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 0; unsigned long b = 1UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 227860140ULL; unsigned long b = 4294967294UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; int b = 17; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967296ULL; int b = 41; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-640273333); long b = 255L; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 65536; unsigned long b = 3UL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967294u; unsigned long long b = 221010431ULL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1556711791UL; unsigned long b = 65536UL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1099511627776LL; unsigned long long b = 2147483648ULL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 2147483647L; int b = (-2); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; long long b = (-181618794LL); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967295UL; int b = 5; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-65536L); long b = 65536L; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2UL; unsigned long b = 3UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1u; unsigned b = 4294967294u; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1u; long b = (-1972819448L); auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-103630783L); int b = (-2147483647); auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1252237769LL; long long b = 509740576LL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 630107913; long b = (-780117909L); auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967295ULL; long long b = 1099511627776LL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1u; int b = (-700765849); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 18446744073709551615ULL; int b = 65535; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 4294967296LL; long b = (-2147483647L - 1); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 885427424UL; int b = 0; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 621992553ULL; int b = (-2147483647); auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-2LL); unsigned b = 4294967295u; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 3UL; unsigned b = 2147483647u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 255; long long b = 2147483647LL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2147483647L); unsigned b = 986649358u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1985083117u; long b = 1000000L; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-4294967297LL); long b = (-1L); auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483647u; unsigned b = 1048546595u; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 87267436LL; unsigned long long b = 1099511627776ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 65535L; unsigned long long b = 3ULL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 65536UL; long b = (-1L); auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1263767416UL; int b = 59; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-100L); unsigned b = 65536u; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 130632927; int b = (-1010748491); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 3u; unsigned b = 4294967294u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1744378644UL; unsigned b = 2147483647u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 7UL; unsigned long long b = 4294967294ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-2); int b = 65535; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2; unsigned b = 7u; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 479059046u; long long b = 2LL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1892635396UL; unsigned long long b = 0ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-65536L); long long b = (-4294967297LL); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1191427976UL; int b = 15; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2074269576UL; long long b = 1000000LL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 566703285u; unsigned b = 2147483647u; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-331038575LL); long long b = 9223372036854775807LL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 3L; unsigned long b = 1024184703UL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2ULL; long long b = 7LL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
}
