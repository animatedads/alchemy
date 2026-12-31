 #include <complex>
int main(){ std::complex<double> a(1,2); std::cout << 2.0 - a << ' ' << 2.0 / a << ' ' << a / 2.0 << ' ' << (a == 1.0) << (a != a) << (std::complex<double>(3,0) == 3.0) << '\n'; return 0; }
