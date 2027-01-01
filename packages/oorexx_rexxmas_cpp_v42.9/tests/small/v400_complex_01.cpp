 #include <complex>
int main(){ std::complex<double> a(1,2), b(3,-1); auto c = a + b; std::cout << c.real() << ' ' << c.imag() << '\n'; return 0; }
