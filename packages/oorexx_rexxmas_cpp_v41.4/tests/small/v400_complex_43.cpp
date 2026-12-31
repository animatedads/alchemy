 #include <complex>
int main(){ std::vector<std::complex<double>> v{{1,2},{3,4},{5,6}}; std::complex<double> p(1,0); for (const auto& z : v) p *= z; std::sort(v.begin(), v.end(), [](auto& x, auto& y){ return std::abs(x) > std::abs(y); }); std::cout << p << v[0] << v.size() << '\n'; return 0; }
