 #include <complex>
int main(){ std::complex<double> a(1,2), b(a), c = a; c += 1.0; std::cout << a << b << c << (a == b) << (a == c) << std::boolalpha << (a != c) << '\n'; return 0; }
