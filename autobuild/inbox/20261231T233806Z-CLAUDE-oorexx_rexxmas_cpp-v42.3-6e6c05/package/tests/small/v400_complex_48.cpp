 #include <cmath>
int main(){ std::cout << std::setprecision(17); for (double x = 0.1; x < 3; x += 0.37) for (double y = 0.05; y < 3; y += 0.41) std::cout << std::hypot(x, y) << ' '; std::cout << '\n'; return 0; }
