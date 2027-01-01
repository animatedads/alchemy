 struct R { int n; R(int x) : n(x) { std::cout << "+" << n << " "; } ~R() { std::cout << "-" << n << " "; } };
int main(){ { std::priority_queue<std::pair<int, std::shared_ptr<R>>> q; q.push({1, std::make_shared<R>(1)}); q.emplace(2, std::make_shared<R>(2)); q.pop(); std::cout << "| "; } std::cout << '\n'; return 0; }
