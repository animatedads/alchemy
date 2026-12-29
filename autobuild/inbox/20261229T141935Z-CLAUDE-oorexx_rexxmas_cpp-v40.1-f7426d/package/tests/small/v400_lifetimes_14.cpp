 struct R { int n; R(int x) : n(x) { std::cout << "+" << n << " "; } ~R() { std::cout << "-" << n << " "; } };
int main(){ { std::unordered_map<int, R> m; m.try_emplace(1, 1); m.try_emplace(2, 2); std::deque<R> d; d.emplace_back(3); d.emplace_front(4); std::list<R> l; l.emplace_back(5); std::cout << "| "; } std::cout << '\n'; return 0; }
