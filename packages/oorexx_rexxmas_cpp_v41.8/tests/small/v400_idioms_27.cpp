 struct P { int n; int val() const { return n; } };
int main(){ std::array<P, 2> a{{{1},{2}}}; std::array<std::pair<int,int>, 2> b{{{1,2},{3,4}}}; std::array<P, 2> c = {{{5},{6}}}; std::cout << a[1].n << b[1].second << c[0].n << '\n'; return 0; }
