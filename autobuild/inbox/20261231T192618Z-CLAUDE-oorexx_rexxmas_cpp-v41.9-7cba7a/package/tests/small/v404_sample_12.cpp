 template <typename... A> auto sum(A... a) { return (a + ...); } template <typename... A> int count(A...) { return sizeof...(A); } template <typename... A> void print_all(A... a) { ((std::cout << a << ' '), ...); std::cout << '\n'; }
int main(){ std::cout << sum(1, 2, 3, 4) << count(1, 'a', "s") << '\n'; print_all("a", 1, 2.5); return 0; }
