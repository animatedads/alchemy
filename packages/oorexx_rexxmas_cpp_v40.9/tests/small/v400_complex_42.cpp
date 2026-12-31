 #include <complex>
int main(){ std::complex<float> a(0.1f, 0.2f), b(0.3f, 0.7f); std::cout << std::setprecision(9) << a + b << a - b << a * b << a / b << std::norm(b) << ' ' << std::abs(b) << std::conj(a) << '\n'; return 0; }
