 #include <complex>
int main(){ using namespace std::complex_literals; auto z = 1.0 + 2i; std::cout << z << ' ' << std::real(z) << ' ' << std::imag(z) << '\n'; return 0; }
