 #include <complex>
int main(){ using C = std::complex<double>; C z = C(1,2) * C(3,4) + C(0.5); typedef std::complex<float> CF; CF f(1,2); std::cout << z << f << (z == C(-4.5,10)) << '\n'; return 0; }
