 struct T { int n; T(int x) : n(x) {} T(const T& o) : n(o.n) {} T(T&& o) noexcept : n(o.n) {} ~T() { std::cout << "d" << n << ' '; } };
int main(){ { std::forward_list<T> f; f.push_front(T{1}); f.push_front(T{2}); f.push_front(T{3}); std::cout << "| "; } std::cout << '\n'; return 0; }
