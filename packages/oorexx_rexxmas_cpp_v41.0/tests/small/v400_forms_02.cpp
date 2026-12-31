 #include <functional>
int main(){ struct K { int n; int get(int x) const { return n + x; } }; K k{5}; auto g = std::bind_front(&K::get, k); auto h = std::bind_front(&K::get, &k); k.n = 9; std::cout << g(1) << ' ' << h(1) << '\n'; return 0; }
