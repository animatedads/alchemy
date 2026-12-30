 #include <random>
int main(){ std::mt19937 g(42); std::uniform_int_distribution<int> d(1, 100); std::vector<int> v(5); for (auto& x : v) x = d(g); std::shuffle(v.begin(), v.end(), g); std::cout << v[0] << ' ' << v[4] << ' ' << g() << '\n'; return 0; }
