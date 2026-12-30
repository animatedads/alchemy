 struct R { int n; R(int x) : n(x) { std::cout << "+" << n << " "; } ~R() { std::cout << "-" << n << " "; } };
int main(){ { std::unordered_map<int, std::shared_ptr<R>> m; m[1] = std::make_shared<R>(1); m.emplace(2, std::make_shared<R>(2)); std::cout << "| "; } std::cout << '\n'; return 0; }
