 #include <complex>
int main(){ std::complex<double> z = 2.0; std::complex<double> w{1.5, -2.5}; std::complex<double> u = {3, 4}; z = w; w = 7.0; std::cout << z << w << u << std::setw(12) << u << '|' << std::fixed << std::setprecision(2) << z << '\n'; return 0; }
