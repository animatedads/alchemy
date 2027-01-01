 struct R { int n; R(int x) : n(x) { std::cout << "+" << n << " "; } ~R() { std::cout << "-" << n << " "; } };
int main(){ { std::map<int, std::unique_ptr<R>> m; m[2] = std::make_unique<R>(2); m[1] = std::make_unique<R>(1); std::cout << "| "; } std::cout << '\n'; return 0; }
