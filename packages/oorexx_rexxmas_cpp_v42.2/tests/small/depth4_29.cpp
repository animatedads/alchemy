 #include <iterator>
int main(){ std::vector<int> v{1}; std::fill_n(std::back_inserter(v), 2, 7); std::fill_n(v.begin(), 2, 5); std::generate_n(std::back_inserter(v), 2, [n = 0]() mutable { return ++n; }); for (int x : v) std::cout << x; std::cout << '\n'; return 0; }
