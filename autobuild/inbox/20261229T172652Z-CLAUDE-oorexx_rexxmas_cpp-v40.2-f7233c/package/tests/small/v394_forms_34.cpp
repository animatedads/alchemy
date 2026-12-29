 int sum(std::span<const int> s) { int r = 0; for (int x : s) r += x; return r; }
int main(){ std::vector<int> t{1,2,3,4}; int a[3] = {5,6,7}; std::cout << sum(std::span<const int>(t)) << sum(std::span(a)) << sum(std::span<int>(t).last(2)) << sum(t) << sum(a) << sum(std::span<int, 3>(a)); return 0; }
