 #include <complex>
int main(){ std::complex<double> a(1.1,2.2), b(3.3,-4.4); std::cout << std::setprecision(17) << a*b << a/b << b/a << std::abs(a) << ' ' << std::abs(b) << ' ' << std::arg(b) << ' ' << std::norm(a) << '\n'; return 0; }
