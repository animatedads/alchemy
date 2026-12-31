 struct T { int n; T(int n) : n(n) {} T(const T& o) : n(o.n) { std::cout << "C"; } ~T() { std::cout << "~" << n; } };
int main(){ { std::map<int,T> m, o; m.emplace(2, 2); o.emplace(2, 9); auto r = o.insert(m.extract(2)); std::cout << "k" << r.inserted << r.node.mapped().n; } std::cout << "d"; return 0; }
