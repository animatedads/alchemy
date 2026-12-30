 #include <complex>
int main(){ std::complex<double> z(1,2); std::cout << (z + 1.0).real() << (-z).imag() << std::conj(z).imag() << (z * z).real() << '\n'; std::complex<double> w; std::cout << w << std::complex<double>(5) << std::complex<float>{} << '\n'; return 0; }
