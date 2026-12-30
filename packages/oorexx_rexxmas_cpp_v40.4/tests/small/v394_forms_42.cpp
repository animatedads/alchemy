 struct T { int n; T(int n) : n(n) {} T(const T& o) : n(o.n) { std::cout << "C"; } ~T() { std::cout << "~" << n; } };
int main(){ { std::map<int,T> m, o; m.emplace(1, 1); m.emplace(2, 2); o.emplace(2, 9); std::cout << "a"; o.insert(m.extract(1)); std::cout << "b"; o.insert(m.extract(2)); std::cout << "c" << m.size() << o.size() << o.at(1).n << o.at(2).n; } std::cout << "d"; return 0; }
