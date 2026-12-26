#include <bits/stdc++.h>
long long sq(long long x){ return x * x; }
struct A { long long v; unsigned long long u; };
template<class T> T twice(T x){ return x + x; }
int main(){ long long a = 5000000000LL; unsigned long long b = 18446744073709551615ULL; long long c = a * 3 % 7; std::vector<long long> v{1, 2, 3}; long long s = 0; for (auto x : v) s += x;
 std::cout<<a<<' '<<b<<' '<<c<<' '<<s<<' '<<sq(100000)<<' '<<twice(a)<<' '<<twice<long long>(3)<<' '<<std::max(a, 7LL)<<' '<<sizeof(long long)<<'\n';
 A q{-1, 2}; q.u += 1ULL << 40; std::map<long long, long long> m; m[a] = 1; printf("%lld %llu %zu %lld\n", q.v, q.u, m.size(), std::accumulate(v.begin(), v.end(), 0LL));
 long long arr[3] = {3, 1, 2}; std::sort(arr, arr + 3); std::cout<<arr[0]<<std::abs(-a)<<' '<<std::to_string(a)<<' '<<std::stoll("42")<<' '<<static_cast<long long>(3.9)<<' '<<(a > 1u)<<' '<<std::numeric_limits<long long>::max()<<' '<<LLONG_MIN<<'\n';
 auto z = a + 1; auto y = 1LL + 1u; auto w = b + a; std::cout<<std::is_same_v<decltype(z), long long><<std::is_same_v<decltype(y), long long><<std::is_same_v<decltype(w), unsigned long long><<std::is_same_v<decltype(1L + 1LL), long long><<std::is_same_v<decltype(1UL + 1LL), unsigned long long><<std::is_signed_v<long long><<std::is_integral_v<unsigned long long><<'\n';
 unsigned long long h = 1469598103934665603ULL; for (char ch : std::string("abc")) { h ^= (unsigned char)ch; h *= 1099511628211ULL; } std::cout<<h<<' '<<(a << 3)<<' '<<(b >> 60)<<' '<<~0ULL<<' '<<-a / 3<<'\n'; }
