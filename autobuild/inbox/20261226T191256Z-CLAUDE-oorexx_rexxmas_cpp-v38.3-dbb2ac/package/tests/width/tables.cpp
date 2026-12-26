#include <bits/stdc++.h>
struct S { char c; long l; char d; long long q; void* p; };
int main(){
  printf("%zu %zu %zu %zu %zu %zu %zu %zu\n", sizeof(long), sizeof(unsigned long), sizeof(void*), sizeof(std::size_t), sizeof(long long), sizeof(std::ptrdiff_t), sizeof(S), sizeof(std::int64_t));
  long a = -2147483649LL; long b = 2147483648LL; long c = 4294967296LL; long d = 0xFFFFFFFF; long e = 0x100000000LL; long f = 0xFFFFFFFFFFFFFFFFULL;
  printf("%ld %ld %ld %ld %ld %ld\n", a, b, c, d, e, f);
  long s1 = 0x7FFFFFFFL << 1; long s2 = 0x80000000L << 1; long s3 = 0xFFFFFFFFL << 1; printf("%lx %lx %lx\n", (unsigned long)s1, (unsigned long)s2, (unsigned long)s3);
  printf("%zu %zu %zu %zu\n", sizeof(4294967295), sizeof(2147483648), sizeof(0x100000000), sizeof(1L));
  printf("%ld %ld %lu %d %d %d\n", LONG_MAX, LONG_MIN, ULONG_MAX, LONG_MAX == INT_MAX, std::numeric_limits<long>::max() == INT_MAX, (int)std::numeric_limits<unsigned long>::digits);
  unsigned long u = 0; u -= 1; long w = 2147483647; unsigned long x = w; x += 1; std::vector<int> v; printf("%lu %lu %d %d\n", u, x, v.size() - 1 == 4294967295u, std::is_same_v<std::size_t, unsigned>);
  long long big = 1LL << 40; long n = big; unsigned long m = big + 5; printf("%lld %ld %lu %d %d\n", big, n, m, std::is_same_v<decltype(1L + 1u), unsigned long>, std::is_same_v<decltype(1LL + 1UL), long long>);
  long arr[2] = {1, -2}; unsigned char p[8]; std::memcpy(p, arr, 2 * sizeof(long) < 8 ? 2 * sizeof(long) : 8); printf("%02x%02x%02x%02x%02x%02x%02x%02x %d\n", p[0], p[1], p[2], p[3], p[4], p[5], p[6], p[7], std::is_same_v<std::int64_t, long long>);
  std::uint64_t h = 0xcbf29ce484222325ULL; h ^= 97; h *= 0x100000001b3ULL; long r = std::stol("123"); printf("%llu %ld %d\n", (unsigned long long)h, r, (int)sizeof(std::uintptr_t));
}
