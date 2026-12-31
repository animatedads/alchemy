 struct P { int n; int val() const { return n; } };
int main(){ std::array<P, 2> a{{{1},{2}}}; std::cout << a[0].n << a.begin()->val() << '\n'; return 0; }
