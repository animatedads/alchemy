 #include <complex>
int main(){ std::complex<double> z(1,2); std::complex<double>& r = z; r += 1.0; const std::complex<double>& c = z; std::cout << c << std::real(c) << (z == r) << '\n'; return 0; }
