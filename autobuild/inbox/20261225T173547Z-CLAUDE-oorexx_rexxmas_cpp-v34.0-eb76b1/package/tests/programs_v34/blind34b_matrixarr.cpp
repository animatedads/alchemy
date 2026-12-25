#include <iostream>
#include <array>
#include <cstring>
#include <cmath>
constexpr int N = 3; using Mat = std::array<std::array<double, N>, N>;
double det(const Mat& m) { return m[0][0] * (m[1][1] * m[2][2] - m[1][2] * m[2][1]) - m[0][1] * (m[1][0] * m[2][2] - m[1][2] * m[2][0]) + m[0][2] * (m[1][0] * m[2][1] - m[1][1] * m[2][0]); }
Mat transpose(Mat m) { for (int i = 0; i < N; ++i) for (int j = i + 1; j < N; ++j) std::swap(m[i][j], m[j][i]); return m; }
int board[4][4]; int solve(int r, int cols, int d1, int d2) { if (r == 6) return 1; int c = 0; for (int i = 0; i < 6; ++i) { int a = 1 << i, b = 1 << (r + i), d = 1 << (r - i + 6); if ((cols & a) || (d1 & b) || (d2 & d)) continue; c += solve(r + 1, cols | a, d1 | b, d2 | d); } return c; }
struct V3 { double x, y, z; double len() const { return std::sqrt(x * x + y * y + z * z); } V3 cross(const V3& o) const { return {y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x}; } double dot(const V3& o) const { return x * o.x + y * o.y + z * o.z; } };
int main() { Mat m{{{1, 2, 3}, {4, 5, 6}, {7, 8, 10}}}; std::cout << det(m) << ' ' << transpose(m)[0][2] << ' ' << m[0][2] << '\n'; for (int i = 0; i < 16; ++i) board[i / 4][i % 4] = i * i; int tr = 0; for (int i = 0; i < 4; ++i) tr += board[i][i]; std::cout << tr << ' ' << solve(0, 0, 0, 0) << '\n'; V3 a{1, 2, 2}, b{0, 1, 0}; auto c = a.cross(b); std::cout << a.len() << ' ' << c.x << c.y << c.z << ' ' << a.dot(b) << ' ' << std::pow(2, 10) << ' ' << std::hypot(3.0, 4.0) << ' ' << std::round(2.5) << std::floor(-1.5) << std::ceil(1.2) << '\n'; char buf[16]; std::strcpy(buf, "hello"); std::strcat(buf, " c"); std::cout << buf << std::strlen(buf) << std::strcmp(buf, "hello") << '\n'; }
