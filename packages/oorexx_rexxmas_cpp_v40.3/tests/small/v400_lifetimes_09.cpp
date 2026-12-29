 struct R { int n; R(int x) : n(x) { std::cout << "+" << n << " "; } ~R() { std::cout << "-" << n << " "; } };
int main(){ { std::unordered_map<std::string, std::unique_ptr<R>> m; m["a"] = std::make_unique<R>(1); m.erase("a"); m["b"] = std::make_unique<R>(2); std::cout << "| "; } std::cout << '\n'; return 0; }
