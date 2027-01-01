 struct T { int n; T(int x) : n(x) { std::cout << "c" << n << ' '; } T(const T& o) : n(o.n) { std::cout << "C" << n << ' '; } T(T&& o) noexcept : n(o.n) { std::cout << "M" << n << ' '; } ~T() { std::cout << "d" << n << ' '; } };
int main(){ std::forward_list<T> f{T{1}, T{2}}; std::cout << "| "; f.push_front(T{3}); std::cout << "| " << f.front().n << ' '; return 0; }
