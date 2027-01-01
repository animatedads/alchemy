 #include <thread>
int main(){ std::mutex m; std::vector<int> out; std::vector<std::thread> ts; for (int i = 0; i < 3; ++i) ts.emplace_back([&, i] { std::lock_guard<std::mutex> g(m); out.push_back(i); }); for (auto& t : ts) t.join(); std::sort(out.begin(), out.end()); std::cout << out.size() << out[2] << '\n'; return 0; }
