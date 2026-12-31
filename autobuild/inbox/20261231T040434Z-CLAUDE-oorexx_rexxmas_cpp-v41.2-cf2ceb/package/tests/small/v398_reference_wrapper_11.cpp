 struct P { int n; };
int main(){ P p{1}; std::reference_wrapper<P> r = p; r.get().n = 5; std::cout << p.n << r.get().n; std::vector<std::reference_wrapper<P>> v{p}; v[0].get().n++; std::cout << p.n; std::list<int> l{1,2,3}; std::vector<std::reference_wrapper<int>> rv(l.begin(), l.end()); rv[1].get() = 8; for (int i : l) std::cout << i; return 0; }
