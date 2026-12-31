 #include <complex>
int main(){ std::complex<double> a(3,4); std::cout << std::abs(a) << ' ' << std::norm(a) << ' ' << std::conj(a) << '\n'; return 0; }
