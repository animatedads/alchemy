 #include <complex>
int main(){ auto f = [](std::complex<double> z) { return z * z; }; std::complex<double> r = f({0, 1}); std::cout << r << f(2.0) << '\n'; return 0; }
