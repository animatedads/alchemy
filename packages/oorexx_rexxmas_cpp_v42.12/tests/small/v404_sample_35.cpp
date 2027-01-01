 #include <atomic>
int main(){ std::atomic<int> n{0}; std::mutex m; std::vector<std::thread> ts; for (int i = 0; i < 3; ++i) ts.emplace_back([&]{ for (int k = 0; k < 10; ++k) { std::lock_guard<std::mutex> l(m); ++n; } }); for (auto& t : ts) t.join(); std::cout << n.load() << n.fetch_add(2) << n << '\n'; return 0; }
