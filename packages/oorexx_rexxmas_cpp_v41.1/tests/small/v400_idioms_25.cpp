 struct P { int n; int val() const { return n; } };
int main(){ std::deque<P> d{{3}}; d.push_front({4}); std::cout << d.begin()->val() << d.rbegin()->val() << '\n'; return 0; }
