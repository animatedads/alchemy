 #include <complex>
int main(){ std::vector<std::complex<double>> v{{1,1},{2,-1}}; std::complex<double> s; for (auto& x : v) s += x; std::cout << s << ' ' << v.size() << '\n'; return 0; }
