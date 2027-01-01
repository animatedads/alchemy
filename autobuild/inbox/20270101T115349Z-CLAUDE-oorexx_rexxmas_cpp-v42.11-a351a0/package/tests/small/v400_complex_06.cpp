 #include <complex>
int main(){ std::complex<double> a(1,2); a += 2.0; a *= std::complex<double>(0,1); std::cout << a << ' ' << -a << ' ' << a * 2.0 << ' ' << 2.0 + a << '\n'; return 0; }
