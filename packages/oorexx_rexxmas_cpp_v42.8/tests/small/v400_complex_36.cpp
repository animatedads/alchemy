 #include <complex>
int main(){ std::complex<double> z(1,2); z = 1; z += 1; z *= 2; std::cout << z << (z == 4.0) << '\n'; return 0; }
