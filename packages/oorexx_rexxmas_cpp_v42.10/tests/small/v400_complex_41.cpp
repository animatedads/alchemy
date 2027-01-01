 #include <complex>
int main(){ std::complex<double> z(1e10, 1e-10); std::cout << std::setprecision(17) << z * z << z / std::complex<double>(3e5, -7e-3) << std::abs(z) << '\n'; return 0; }
