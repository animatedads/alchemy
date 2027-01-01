 #include <cmath>
int main(){ double hyp = std::hypot(1e-200, 1e-200); float hf = std::hypot(3.0f, 4.0f); std::cout << std::setprecision(17) << hyp << ' ' << hf << ' ' << std::hypot(0.1, 0.3) << ' ' << std::hypot(7.0, 0.0) << ' ' << std::hypot(-5.5, 12.25) << ' ' << std::hypot(1e10, 1.0) << '\n'; return 0; }
