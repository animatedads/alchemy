 struct T { int n; T(int x) : n(x) {} T(const T& o) : n(o.n) {} T(T&& o) noexcept : n(o.n) {} ~T() { std::cout << "d" << n << ' '; } };
int main(){ { std::forward_list<T> f{T{1}, T{2}}; std::cout << "| "; } std::cout << '\n'; return 0; }
