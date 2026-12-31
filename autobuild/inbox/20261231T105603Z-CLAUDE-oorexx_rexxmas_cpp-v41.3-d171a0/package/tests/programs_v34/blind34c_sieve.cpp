#include <iostream>
#include <vector>
#include <cmath>
#include <numeric>
#include <algorithm>
#include <iomanip>
std::vector<int> primes(int n) { std::vector<bool> c(n + 1, true); c[0] = c[1] = false; for (int i = 2; i * i <= n; ++i) if (c[i]) for (int j = i * i; j <= n; j += i) c[j] = false; std::vector<int> p; for (int i = 0; i <= n; ++i) if (c[i]) p.push_back(i); return p; }
long long powmod(long long b, long long e, long long m) { long long r = 1; b %= m; while (e) { if (e & 1) r = r * b % m; b = b * b % m; e >>= 1; } return r; } int collatz(long n) { int s = 0; while (n != 1) { n = n % 2 ? 3 * n + 1 : n / 2; ++s; } return s; } double newton(double x) { double g = x; for (int i = 0; i < 30 && std::abs(g * g - x) > 1e-12; ++i) g = (g + x / g) / 2; return g; }
template<class F> double simpson(F f, double a, double b, int n) { double h = (b - a) / n, s = f(a) + f(b); for (int i = 1; i < n; ++i) s += f(a + i * h) * (i % 2 ? 4 : 2); return s * h / 3; }
int main() { auto p = primes(60); std::cout << p.size() << ' ' << p.back() << ' ' << std::accumulate(p.begin(), p.end(), 0) << ' ' << powmod(3, 200, 1000007) << ' ' << collatz(27) << ' ' << std::lcm(12, 18) << '\n'; std::cout << std::fixed << std::setprecision(6) << newton(2) << ' ' << simpson([](double x) { return x * x; }, 0, 3, 10) << ' ' << std::sin(1.0) << ' ' << std::exp(1.0) << ' ' << std::log(10.0) << '\n'; std::vector<double> v{2, 4, 4, 4, 5, 5, 7, 9}; double m = std::accumulate(v.begin(), v.end(), 0.0) / v.size(); double var = 0; for (double x : v) var += (x - m) * (x - m); std::cout << m << ' ' << std::sqrt(var / v.size()) << '\n'; }
