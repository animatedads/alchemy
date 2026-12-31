 struct P { int n; int val() const { return n; } };
int main(){ std::forward_list<P> f{P{5}, P{6}}; std::cout << f.front().n << f.begin()->val() << '\n'; f.push_front({7}); f.emplace_front(P{8}); std::cout << f.front().val() << std::next(f.begin())->val() << '\n'; return 0; }
