 #include <complex>
int main(){ std::complex<double> a(1,2); std::map<int, std::complex<double>> m; m[1] = a; m[2] += a; std::cout << m[1] + m[2] << m.size() << '\n'; return 0; }
