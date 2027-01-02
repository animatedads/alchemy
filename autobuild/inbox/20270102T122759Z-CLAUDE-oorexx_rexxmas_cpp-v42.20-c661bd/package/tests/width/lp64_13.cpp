#include <iostream>
#include <type_traits>
int main(){
  { int a = (-65536); long b = 753577834L; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2147483647L - 1); unsigned long b = 1465506206UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1983111480; unsigned long b = 2147483648UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 612366382u; unsigned long b = 0UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2147483648UL; unsigned long long b = 0ULL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 499496811L; unsigned b = 7u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 0u; long long b = 65535LL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967295UL; int b = (-65536); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 958384528ULL; int b = 100; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-1L); unsigned long long b = 1692772200ULL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 3LL; unsigned b = 1174997140u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 7ULL; int b = 62; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1UL; long b = 66677702L; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 3ULL; unsigned long long b = 830706346ULL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1466239743UL; unsigned b = 2147483647u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2147483646; long long b = 4294967296LL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 100; int b = (-1); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2147483647UL; int b = 100; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483647u; long b = (-100L); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2011761547ULL; unsigned b = 2147483647u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 65535; long b = 962737179L; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1358196478UL; long b = 1L; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2147483647LL; unsigned b = 1479003383u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 7UL; unsigned long b = 1396245439UL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 0UL; int b = 1000000; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 3u; unsigned b = 4294967294u; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; unsigned long b = 2147483648UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2LL; unsigned long long b = 4294967296ULL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 7u; unsigned b = 7u; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 3LL; unsigned long long b = 1329893031ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1L; unsigned b = 4294967294u; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 100L; unsigned long long b = 255ULL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1781824845u; unsigned long long b = 3ULL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-65536L); int b = (-3); auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 970938763ULL; int b = (-2147483647); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 18446744073709551615ULL; unsigned b = 1u; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 511058546UL; int b = (-2147483647 - 1); auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 238598444UL; int b = 27; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967295UL; int b = 7; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1812050479ULL; long b = 2147483647L; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1483593760u; unsigned long long b = 255ULL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1296232255); unsigned long b = 0UL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 9223372036854775807LL; long long b = 214151212LL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-2147483648LL); long long b = 1027915952LL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967294UL; long b = 1563025666L; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967295UL; unsigned long long b = 3ULL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1; int b = 2; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 65536ULL; unsigned long b = 2147483648UL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 0LL; long b = (-337025827L); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; long b = (-160023819L); auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 131668767u; int b = 5; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1ULL; long long b = 1570546979LL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1064791053UL; long b = 100L; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 255u; unsigned long b = 65536UL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 157003176LL; int b = 35; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 62782460; long b = 428632973L; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 62508699L; unsigned long b = 2028908691UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483647u; int b = 27; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 405855506ULL; long b = 65535L; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 3UL; unsigned long long b = 2147483647ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 756331089u; long long b = (-1623879041LL); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1221461401ULL; int b = 23; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1192401485; unsigned long long b = 2ULL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 65535L; int b = 47; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 729349362ULL; unsigned long long b = 1416470121ULL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; long b = (-3L); auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 673182958ULL; unsigned long long b = 1ULL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1096558840UL; long b = (-1L); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 65535LL; unsigned long long b = 4294967294ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1851021400ULL; unsigned b = 484370251u; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1924154702; long long b = 1099511627776LL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 0L; int b = 0; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1159869057UL; unsigned long long b = 1099511627776ULL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 4294967296LL; long long b = (-184649243LL); auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967295UL; int b = 637117023; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; unsigned long b = 7UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2UL; unsigned long long b = 814711945ULL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-1185900389LL); unsigned long long b = 2147483647ULL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 65535; long long b = (-2147483647LL); auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1151417062LL; unsigned b = 65536u; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 7UL; long b = (-1207662405L); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 100; unsigned b = 0u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 0LL; int b = 1126948023; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-2147483647 - 1); long b = (-2147483647L - 1); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1ULL; unsigned long long b = 155542748ULL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-215470500); unsigned b = 0u; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1561421164UL; long long b = (-9223372036854775807LL); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-1581717009LL); long b = (-100L); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 996855444; unsigned long b = 3UL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-65536); long long b = (-1957661596LL); auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-2); unsigned b = 65536u; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1187906400ULL; unsigned long long b = 1ULL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 3u; unsigned b = 1860364554u; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-3); unsigned b = 2147483648u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2ULL; unsigned b = 1722427484u; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2147483648ULL; int b = 23; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967295UL; long b = 255L; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2147483646; long b = (-2147483647L); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1L; int b = 6; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 2147483647L; int b = 1; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1; unsigned long long b = 18446744073709551615ULL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 3L; long long b = 4294967296LL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 612585207LL; unsigned long long b = 844835135ULL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 7LL; long long b = 65535LL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 65536UL; unsigned long long b = 892198473ULL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-336705448LL); long b = (-65536L); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1099511627776ULL; long long b = 100LL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 4294967296LL; int b = 2147483647; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1; unsigned long long b = 65536ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-348300292LL); unsigned long b = 4294967294UL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-644417923LL); unsigned b = 4294967295u; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 360492217L; unsigned b = 4294967294u; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; int b = 40; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1788961418LL; long long b = 9223372036854775807LL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1099511627776LL; int b = (-2147483647); auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-1396217413L); long long b = (-65536LL); auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 255; long b = 3L; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2147483648UL; unsigned long long b = 1453715766ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 65536LL; unsigned long long b = 2147483648ULL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 255ULL; unsigned b = 1u; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1099511627776LL; long b = 2147483646L; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1070967895ULL; int b = (-120526122); auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2UL; long long b = (-65536LL); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-1530610023L); long b = (-1816648046L); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 4294967296LL; unsigned b = 7u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1UL; unsigned b = 1u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 3L; long b = (-1454516653L); auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 7L; long long b = 3LL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 0L; unsigned long long b = 1886305180ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 3; int b = 16; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-1448577076LL); unsigned b = 4294967295u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 9223372036854775807LL; unsigned b = 1387090517u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483647u; int b = 0; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-3); unsigned long long b = 1099511627776ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1390022443UL; long long b = (-3LL); auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 65536; long b = (-65536L); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-987014009); unsigned b = 4294967295u; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2147483647LL; int b = (-714852866); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1000000L; unsigned long long b = 809151798ULL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1783621678LL; int b = 2147483646; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 484884829u; int b = 65536; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1636476225ULL; unsigned long b = 3UL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1364093514UL; long b = 1225460573L; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1876313464LL; int b = 0; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2147483646; int b = 8; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 7u; unsigned b = 1776140075u; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-1426102681LL); int b = 100; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1548974103ULL; long b = 65536L; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2L); int b = (-65536); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 0ULL; unsigned long b = 2UL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1073301495u; unsigned b = 3u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967295UL; unsigned long b = 2UL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-65536L); unsigned b = 3u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 7UL; long long b = 7LL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967294UL; unsigned b = 1499118593u; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 277894549ULL; unsigned long long b = 2147483648ULL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967294ULL; unsigned long b = 2UL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 65535L; unsigned long b = 1385048225UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 194869041; unsigned long long b = 2147483648ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 3ULL; long long b = 65535LL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2147483647L - 1); int b = (-2); auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 3u; unsigned long b = 2147483648UL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-1L); long b = 860083270L; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 0UL; long long b = 2147483646LL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 65536u; int b = 31; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; int b = 24; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 9223372036854775807ULL; long long b = 1113556492LL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1; long long b = (-65536LL); auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2ULL; unsigned b = 0u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2147483647LL; long long b = (-1459901282LL); auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 65536UL; int b = 27; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1783128179); unsigned long b = 7UL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-3); unsigned b = 255u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; long b = 2L; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1044549356u; unsigned long b = 1459177005UL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-424990766); unsigned long b = 2UL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 255LL; unsigned b = 1608754723u; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 821185390UL; long b = 1000000L; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 599239985u; int b = 15; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 65535; long b = (-2147483647L); auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-336145577LL); long b = 1469206806L; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 994039511u; int b = 5; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 3ULL; unsigned long b = 4294967295UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1236816631; unsigned long b = 153331035UL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 65535L; unsigned long b = 2147483648UL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967295ULL; int b = 681805752; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1148953954UL; long long b = (-2LL); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 7u; unsigned long long b = 1269811102ULL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 7ULL; unsigned long long b = 1674157937ULL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2147483648UL; unsigned b = 2147483647u; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2u; unsigned long b = 7UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2UL; unsigned b = 516415707u; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1550010799u; int b = 798367978; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1UL; long long b = (-2147483647LL); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 4294967295u; int b = (-2147483647); auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 156848352u; long b = (-2147483647L); auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2147483647ULL; long long b = (-9223372036854775807LL); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; unsigned b = 1950176126u; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483647u; unsigned b = 255u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1178412959ULL; unsigned long long b = 1552244006ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 0UL; long b = (-2L); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1UL; unsigned b = 7u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 255u; int b = (-2147483647 - 1); auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1607193174ULL; unsigned long b = 594112361UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-3L); unsigned long b = 65536UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2147483646; int b = 5; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1625022587UL; long b = (-2147483647L - 1); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 1UL; long long b = (-488918986LL); auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-1509514820LL); unsigned long b = 3UL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 183656211ULL; int b = 40; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 897095612u; long b = 1000000L; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 823273370UL; unsigned b = 827843855u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 3UL; long long b = 1363125243LL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 7L; unsigned long b = 1UL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-2LL); unsigned b = 463082580u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1u; unsigned long long b = 255ULL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 2147483648ULL; unsigned long long b = 1227078979ULL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1502238619u; long b = 2147483646L; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 456670599UL; long b = 65536L; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 0LL; unsigned long b = 0UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 9223372036854775807ULL; long long b = 696241809LL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967295UL; long long b = (-1622099607LL); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967294UL; int b = 20; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 4294967296LL; unsigned b = 65536u; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 4294967296LL; unsigned long b = 942556736UL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 0; long long b = 4294967296LL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1571982685; unsigned long b = 4294967295UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1759002921ULL; unsigned long b = 657138316UL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-2147483647LL); long long b = 1646556344LL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 65536LL; unsigned long long b = 1090854828ULL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 96599594ULL; long b = (-1426550257L); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 3ULL; int b = 0; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 924455930UL; long long b = (-4294967297LL); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 3u; int b = (-2); auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 7ULL; long long b = 1LL; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 3L; unsigned b = 2u; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1000000LL; unsigned long b = 1271402328UL; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 131008063UL; unsigned long b = 2147483648UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 3L; unsigned b = 1u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-3); long long b = (-1LL); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-4294967297LL); unsigned long b = 141589248UL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-2147483648LL); long b = (-2147483647L); auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 9223372036854775807LL; long b = 542076116L; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 216627684LL; unsigned long b = 776814954UL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 65536L; int b = 7; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 1336611644LL; unsigned long b = 3UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 65536LL; unsigned b = 65536u; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2UL; unsigned long long b = 1708994702ULL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2147483647UL; unsigned b = 7u; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 4294967296ULL; long b = (-100L); auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 4294967294UL; unsigned b = 3u; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 65535L; int b = 62; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1099511627776ULL; unsigned b = 7u; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 493936536LL; long b = 920878648L; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 1223399756L; long long b = 1000000LL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 226075702ULL; unsigned long long b = 381939040ULL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 4294967296LL; long b = 1L; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-3); unsigned long b = 4294967295UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 65535LL; long b = 1106091629L; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-1L); unsigned b = 1325570643u; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1516668936u; long long b = 4294967296LL; auto r = a ^ b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1u; unsigned b = 112024113u; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 2147483646; int b = 100; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-1); long long b = 1LL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1964767400ULL; unsigned long long b = 1514044802ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 307011255UL; unsigned long long b = 2ULL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = (-2L); long long b = 255LL; auto r = a * b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 65536; long long b = 1000000LL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 7UL; unsigned long b = 2UL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 107636927UL; long long b = 65536LL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 100L; unsigned long b = 1990399547UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-4294967297LL); unsigned long long b = 2147483647ULL; auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 1914206326u; unsigned b = 4294967294u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 1258310455ULL; unsigned b = 4294967295u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 2147483646L; int b = 255; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 0L; long long b = (-100LL); auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483647u; unsigned b = 2u; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 0ULL; int b = 2147483646; auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long a = 2147483646L; unsigned long b = 4294967295UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 0ULL; long long b = 9223372036854775807LL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = (-2147483647 - 1); long long b = (-1283397718LL); auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 408243761ULL; unsigned long long b = 65536ULL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = (-1749074247LL); unsigned long b = 403418174UL; auto r = a % b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long long a = 440642348ULL; unsigned long b = 1857673675UL; auto r = a | b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 234931234UL; int b = (-3); auto r = a < b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 65536u; int b = 17; auto r = a << b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { int a = 1224068433; unsigned long long b = 0ULL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 3LL; unsigned b = 1755094805u; auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 442854499UL; int b = (-1); auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 65535LL; unsigned long long b = 750994124ULL; auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 2UL; unsigned long b = 1UL; auto r = a >= b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 2147483647u; unsigned long b = 1346492061UL; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { long long a = 2LL; long long b = (-1974470890LL); auto r = a / b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 463102587UL; unsigned b = 1401144757u; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 65536UL; long b = (-1787782133L); auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 255u; unsigned b = 4294967294u; auto r = a == b; std::cout << int(r) << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 65536UL; unsigned long b = 595731429UL; auto r = a & b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 801525036u; int b = (-2147483647); auto r = a + b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned long a = 255UL; int b = (-1062494905); auto r = a - b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
  { unsigned a = 3u; int b = 20; auto r = a >> b; std::cout << r << " " << sizeof(r) << (std::is_signed_v<decltype(r)> ? "s" : "u") << "\n"; }
}
