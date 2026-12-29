 #include <complex>
int main(){ std::complex<int> a(1,2), b(3,4); std::cout << a*b << ' ' << a+b << '\n'; std::complex<float> f(1.5f,2); std::cout << f << ' ' << sizeof f << ' ' << sizeof(std::complex<double>) << '\n'; return 0; }
