 struct V { int n; V(int x = 9) : n(x) { std::cout << "V" << n << ' '; } }; struct L : virtual V { L() : V(1) { std::cout << "L "; } }; struct R : virtual V { R() : V(2) { std::cout << "R "; } }; struct D : L, R { D() : V(3) { std::cout << "D "; } };
int main(){ D d; std::cout << d.n << ' '; d.n = 5; L& l = d; R& r = d; std::cout << l.n << r.n << '\n'; return 0; }
