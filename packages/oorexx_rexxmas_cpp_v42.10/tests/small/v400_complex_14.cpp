 #include <complex>
int main(){ std::complex<float> a(1.1f,2.2f), b(3.3f,-4.4f); std::cout << std::setprecision(9) << a*b << a/b << b/a << std::abs(a) << ' ' << std::norm(a) << ' ' << 2.0f/a << a/3.0f << '\n'; return 0; }
