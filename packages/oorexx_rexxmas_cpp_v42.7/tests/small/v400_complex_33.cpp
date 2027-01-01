 #include <complex>
int main(){ std::complex<float> f(1,2); std::complex<double> d = f; d += f; std::cout << d << '\n'; return 0; }
