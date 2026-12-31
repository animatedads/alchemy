 #include <complex>
int main(){ std::complex<double> a(1,2); a.real(5); a.imag(a.imag() + 1); const std::complex<double> c(a); std::cout << c << ' ' << c.real() + c.imag() << '\n'; a -= c; a /= 2.0; std::cout << a << '\n'; return 0; }
