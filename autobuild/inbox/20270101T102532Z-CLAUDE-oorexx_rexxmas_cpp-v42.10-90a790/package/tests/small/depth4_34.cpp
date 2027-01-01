 struct Worker { std::vector<std::thread> ts; std::mutex m; int total = 0; void start() { ts.emplace_back([this] { std::lock_guard<std::mutex> g(m); total += 5; }); } void stop() { for (auto& t : ts) t.join(); ts.clear(); } };
int main(){ Worker w; w.start(); w.start(); w.stop(); std::cout << w.total << '\n'; return 0; }
