 struct C { int operator()() const { return 3; } C() {} C(const C&) { std::cout << "c"; } ~C() { std::cout << "~"; } };
int main(){ C c; std::function<int()> f = c; std::cout << f(); f = {}; std::cout << "|" << bool(f); std::function<int()> g = C(); std::cout << "|"; g = nullptr; std::cout << "|"; return 0; }
