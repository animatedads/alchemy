 int sq(int x) { return x * x; }
int main(){ struct T { int n; int twice() const { return 2 * n; } }; T t{4}; auto f = std::async(std::launch::deferred, &T::twice, &t); auto g = std::async(std::launch::deferred, sq, 5); std::cout << f.get() << g.get() << '\n'; return 0; }
