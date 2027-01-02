 struct P { int n; int val() const { return n; } };
int main(){ std::array<P, 2> a{{{1},{2}}}; std::cout << a.begin()->val() << (a.end() - 1)->val() << a.rbegin()->val() << '\n'; std::deque<P> d{{3}}; d.push_front({4}); std::cout << d.begin()->val() << d.rbegin()->val() << '\n'; std::forward_list<P> f{{5}}; std::cout << f.begin()->val() << '\n'; return 0; }
