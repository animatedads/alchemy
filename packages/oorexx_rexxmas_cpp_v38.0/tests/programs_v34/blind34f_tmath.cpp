#include <iostream>
#include <cmath>
#include <numeric>
#include <vector>
#include <iomanip>
#include <limits>
#include <functional>
using Fn = std::function<double(double)>; Fn deriv(Fn f, double h = 1e-6) { return [f, h](double x) { return (f(x + h) - f(x - h)) / (2 * h); }; } double bisect(const Fn& f, double a, double b, double eps = 1e-10) { double fa = f(a); if (fa * f(b) > 0) return std::numeric_limits<double>::quiet_NaN(); while (b - a > eps) { double m = std::midpoint(a, b); (fa * f(m) <= 0 ? b : a) = m; } return (a + b) / 2; }
struct Mat { int n; std::vector<double> a; Mat(int k) : n(k), a(k * k) {} double& at(int i, int j) { return a[i * n + j]; } }; std::vector<double> solve(Mat m, std::vector<double> b) { int n = m.n; for (int c = 0; c < n; ++c) { int p = c; for (int r = c + 1; r < n; ++r) if (std::fabs(m.at(r, c)) > std::fabs(m.at(p, c))) p = r; for (int k = 0; k < n; ++k) std::swap(m.at(c, k), m.at(p, k)); std::swap(b[c], b[p]); for (int r = c + 1; r < n; ++r) { double f = m.at(r, c) / m.at(c, c); for (int k = c; k < n; ++k) m.at(r, k) -= f * m.at(c, k); b[r] -= f * b[c]; } } for (int r = n - 1; r >= 0; --r) { for (int k = r + 1; k < n; ++k) b[r] -= m.at(r, k) * b[k]; b[r] /= m.at(r, r); } return b; }
int main() { std::cout << std::setprecision(6) << deriv([](double x) { return x * x * x; })(2) << ' ' << bisect([](double x) { return std::cos(x) - x; }, 0, 1) << ' ' << std::isnan(bisect([](double) { return 1.0; }, 0, 1)) << '\n'; Mat m(3); m.a = {2, 1, -1, -3, -1, 2, -2, 1, 2}; for (double x : solve(m, {8, -11, -3})) std::cout << std::round(x * 1000) / 1000 << ' '; std::cout << std::scientific << std::setprecision(2) << 12345.678 << ' ' << std::defaultfloat << 1e20 << ' ' << 0.00001234 << '\n'; }
