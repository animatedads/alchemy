 #include <numeric>
int main(){ std::vector<std::complex<double>> v(3, {1,1}); v.push_back({2,3}); v.emplace_back(4,5); auto s = std::accumulate(v.begin(), v.end(), std::complex<double>{}); std::cout << s << '\n'; return 0; }
