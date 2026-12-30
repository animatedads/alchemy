 #include <complex>
int main(){ using namespace std::complex_literals; std::complex<double> z = 3.0 + 4i; auto w = z * 1i; std::cout << w << std::abs(z) << ' ' << std::conj(w) << (2.5i).imag() << '\n'; return 0; }
