 #include <thread>
int main(){ std::mutex m; int total = 0; std::vector<std::thread> ts; for (int i = 1; i <= 4; ++i) ts.emplace_back([&m, &total, i] { for (int k = 0; k < 10; ++k) { std::lock_guard<std::mutex> g(m); total += i; } }); for (auto& t : ts) t.join(); std::cout << total << ts.size() << '\n'; return 0; }
