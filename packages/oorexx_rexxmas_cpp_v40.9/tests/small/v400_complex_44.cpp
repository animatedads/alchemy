 double mag(std::complex<double> z) { return std::abs(z); } std::complex<double> twice(const std::complex<double>& z) { return z + z; }
int main(){ std::cout << mag({3,4}) << twice(std::complex<double>(1,1)) << '\n'; return 0; }
