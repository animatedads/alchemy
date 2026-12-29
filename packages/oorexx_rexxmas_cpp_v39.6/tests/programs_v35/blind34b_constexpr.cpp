#include <iostream>
#include <array>
#include <string_view>
#include <cstddef>
constexpr unsigned long fib(int n) { unsigned long a = 0, b = 1; while (n--) { auto t = a + b; a = b; b = t; } return a; }
template<std::size_t N> constexpr auto squares() { std::array<int, N> a{}; for (std::size_t i = 0; i < N; ++i) a[i] = static_cast<int>(i * i); return a; }
constexpr auto kSq = squares<8>(); static_assert(kSq[7] == 49);
constexpr std::size_t hash(std::string_view s) { std::size_t h = 5381; for (char c : s) h = h * 33 + static_cast<unsigned char>(c); return h; }
template<int A, int B> struct Gcd { static constexpr int value = Gcd<B, A % B>::value; }; template<int A> struct Gcd<A, 0> { static constexpr int value = A; };
template<class T, T... Vs> struct Seq { static constexpr std::size_t size = sizeof...(Vs); static constexpr T sum = (Vs + ...); };
constexpr int kLimit = 5; inline constexpr double kPi = 3.14159265358979; enum : int { Small = 1, Large = Small << kLimit };
int main() { constexpr auto f = fib(50); std::cout << f << ' ' << kSq[5] << ' ' << hash("abc") % 1000 << ' ' << Gcd<48, 36>::value << ' ' << Seq<int, 1, 2, 3>::sum << Seq<int, 1, 2, 3>::size << ' ' << Large << ' ' << kPi * 2 << '\n'; int arr[kLimit]{}; arr[2] = 3; std::size_t nz = 0; for (int x : arr) nz += x != 0; std::cout << nz << sizeof(arr) / sizeof(*arr) << '\n'; }
