 #include <complex>
int main(){ std::complex<double> a(1,2); std::map<int, std::complex<double>> m; m[1] = a; m[2] += a; std::cout << m[1] + m[2] << m.size() << '\n'; struct P { std::complex<double> z{1,1}; }; P p; p.z *= 2.0; std::cout << p.z << '\n'; return 0; }
