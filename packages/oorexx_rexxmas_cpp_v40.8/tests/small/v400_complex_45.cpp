 #include <complex>
int main(){ std::complex<double> z(1,2); auto w = z; w.real(9); std::complex<double> u = std::move(z); std::cout << z << w << u << '\n'; std::optional<std::complex<double>> o = z; std::pair<std::complex<double>, int> p{z, 1}; std::cout << *o << p.first << '\n'; return 0; }
