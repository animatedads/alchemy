 #include <future>
int main(){ std::promise<int> p; std::shared_future<int> s = p.get_future(); std::vector<std::shared_future<int>> v{s, s}; p.set_value(5); int t = 0; for (auto& x : v) t += x.get(); std::cout << t << '\n'; return 0; }
