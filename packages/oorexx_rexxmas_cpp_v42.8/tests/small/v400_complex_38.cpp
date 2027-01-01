 #include <complex>
int main(){ std::complex<double> z(0,0); std::cout << -z << z * -1.0 << 2.0 - std::complex<double>(2,0) << std::conj(z) << '\n'; return 0; }
