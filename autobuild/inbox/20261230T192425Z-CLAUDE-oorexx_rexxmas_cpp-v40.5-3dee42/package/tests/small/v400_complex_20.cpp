 #include <complex>
int main(){ std::complex<double> a(1e200,1), b(1,1); std::cout << std::hypot(3.0,4.0) << ' ' << std::setprecision(17) << std::hypot(1.1,2.2) << ' ' << std::hypot(1e300,1e300) << ' ' << std::hypot(1e-300, 3e-300) << ' ' << std::hypot(1.0, 1e-20) << '\n'; return 0; }
