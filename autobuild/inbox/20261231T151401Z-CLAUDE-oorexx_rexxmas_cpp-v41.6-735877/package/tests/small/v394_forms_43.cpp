 struct T { int n; T(int n) : n(n) {} T(const T& o) : n(o.n) { std::cout << "C"; } ~T() { std::cout << "~" << n; } };
int main(){ { std::map<int,T> m, o; m.emplace(1, 1); auto r = o.insert(m.extract(1)); std::cout << r.inserted << r.position->second.n << r.node.empty(); auto h = o.extract(1); std::cout << h.mapped().n << "x"; } std::cout << "d"; return 0; }
