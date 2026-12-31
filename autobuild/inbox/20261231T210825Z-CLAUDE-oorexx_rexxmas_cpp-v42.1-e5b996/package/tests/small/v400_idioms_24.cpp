 struct P { int n; int val() const { return n; } };
int main(){ std::array<P, 2> a{P{1},P{2}}; std::cout << a.begin()->val() << (a.end() - 1)->val() << a.rbegin()->val() << '\n'; return 0; }
