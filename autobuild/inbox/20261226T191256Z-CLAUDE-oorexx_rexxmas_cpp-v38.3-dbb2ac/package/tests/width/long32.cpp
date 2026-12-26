#include <bits/stdc++.h>
struct N { N* next; long v; char c; };
int main(){
  long a = 2147483647; unsigned long u = 4294967295UL; printf("%ld %lu %lx %zu\n", -a, u, u, sizeof(a));
  long b = -5; printf("%lu %lx\n", (unsigned long)b, (unsigned long)b);
  unsigned long w = 1UL << 31; w <<= 1; printf("%lu\n", w);
  std::vector<int> v(3); std::size_t n = v.size(); printf("%zu %d\n", n - 4, (int)(n - 4 > 0));
  long long q = 4000000000LL; long t = (long)q; unsigned long tu = (unsigned long)q; printf("%ld %lu\n", t, tu);
  try { std::stol("3000000000"); printf("no\n"); } catch (const std::out_of_range&) { printf("range\n"); }
  printf("%lld %lu\n", std::stoll("3000000000"), std::stoul("4294967295"));
  long arr[3] = {1, 2, 3}; std::ptrdiff_t d = &arr[2] - &arr[0]; printf("%zu %zu %zu %d\n", sizeof(N), sizeof(arr), sizeof(d), (int)d);
  unsigned long ub = a; ub += a; ub += 1; auto y = 2147483647L + 1u; auto z = 4294967295UL + 1LL;
  std::cout << ub << ' ' << y << sizeof(y) << std::is_unsigned_v<decltype(y)> << ' ' << z << sizeof(z) << std::is_signed_v<decltype(z)> << '\n';
  long sum = 0; for (long i = 0; i < 1000; ++i) sum += i * 2000; std::cout << sum << ' ' << std::numeric_limits<std::size_t>::max() << ' ' << SIZE_MAX << ' ' << std::numeric_limits<long>::min() << '\n';
  std::int64_t h = 1; for (int i = 0; i < 40; ++i) h *= 2; std::uint32_t k = 0xdeadbeef; std::uint64_t m = (std::uint64_t)k << 32 | k; std::cout << h << ' ' << std::hex << m << std::dec << ' ' << sizeof(std::intptr_t) << sizeof(std::int64_t) << '\n';
}
