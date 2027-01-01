 #include <future>
int main(){ int total = 0; std::vector<std::future<void>> v; for (int i = 1; i <= 3; ++i) v.push_back(std::async(std::launch::deferred, [&total, i]{ total += i; })); std::cout << total; for (auto& f : v) f.wait(); std::cout << total << '\n'; return 0; }
