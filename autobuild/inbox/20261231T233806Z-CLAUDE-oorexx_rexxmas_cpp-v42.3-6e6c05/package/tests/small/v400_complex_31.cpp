 #include <complex>
int main(){ std::complex<double> sum(0,0); for (int k = 1; k <= 5; ++k) sum += std::complex<double>(k, -k) * std::complex<double>(0.5, 0.25); std::cout << sum << ' ' << std::abs(sum) << ' ' << std::arg(sum) << '\n'; return 0; }
