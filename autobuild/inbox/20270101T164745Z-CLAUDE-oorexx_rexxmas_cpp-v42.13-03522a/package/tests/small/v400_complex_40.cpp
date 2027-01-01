 #include <complex>
int main(){ std::complex<double> z(3,4); double m = std::abs(z) + std::norm(z) + z.real() * z.imag(); int k = static_cast<int>(std::abs(z)); std::cout << m << k << std::abs(-3) << std::abs(-2.5) << '\n'; return 0; }
