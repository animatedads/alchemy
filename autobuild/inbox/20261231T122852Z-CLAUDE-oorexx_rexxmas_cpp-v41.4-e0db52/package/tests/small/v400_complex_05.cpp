 #include <complex>
int main(){ std::complex<double> a(0,1); std::cout << std::arg(a) << ' ' << (a*a) << ' ' << (a == std::complex<double>(0,1)) << '\n'; return 0; }
