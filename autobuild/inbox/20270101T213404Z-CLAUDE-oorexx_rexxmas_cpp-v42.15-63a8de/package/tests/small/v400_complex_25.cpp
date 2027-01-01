 #include <complex>
int main(){ std::complex<double> z(1,2); auto [x, y] = std::pair(z.real(), z.imag()); std::complex<double>* p = &z; std::cout << p->real() << x + y << (*p + z) << '\n'; return 0; }
