 #include <complex>
int main(){ struct P { std::complex<double> z{1,1}; }; P p; p.z *= 2.0; std::cout << p.z << '\n'; return 0; }
