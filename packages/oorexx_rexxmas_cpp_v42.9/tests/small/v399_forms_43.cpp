 struct K { int n = 0; int operator()() { return ++n; } K() {} K(const K& o) : n(o.n) { std::cout << "c"; } ~K() { std::cout << "~"; } };
int main(){ { K k; { std::function<int()> r = std::ref(k); std::cout << r(); } std::cout << "|"; { std::function<int()> c = k; std::cout << c(); } std::cout << "|" << k.n; } std::cout << "end"; return 0; }
