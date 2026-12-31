 #include <numbers>
int main(){ std::cout << std::numbers::pi << ' ' << std::numbers::e << ' ' << std::midpoint(3, 8) << std::lerp(0.0, 10.0, 0.25) << std::gcd(12, 18) << std::lcm(4, 6) << '\n'; return 0; }
