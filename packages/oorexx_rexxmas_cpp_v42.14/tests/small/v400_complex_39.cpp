 #include <complex>
int main(){ std::complex<double> a(1,2); std::cout << (a == std::complex<double>(1,2) ? "same" : "other") << (a != 1.0 ? 1 : 0) << (1.0 == std::complex<double>(1,0)) << '\n'; return 0; }
