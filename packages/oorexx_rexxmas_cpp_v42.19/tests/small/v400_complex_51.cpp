 #include <complex>
int main(){ static const std::complex<double> k = std::complex<double>(1.1,2.2) / std::complex<double>(3.3,-4.4); std::cout << std::setprecision(17) << k << '\n'; return 0; }
