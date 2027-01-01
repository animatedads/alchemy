 #include <complex>
int main(){ std::complex<double> z(0.1,0.2); std::cout << std::scientific << z << std::fixed << std::setprecision(3) << z * z << std::defaultfloat << std::showpos << -z << '\n'; return 0; }
