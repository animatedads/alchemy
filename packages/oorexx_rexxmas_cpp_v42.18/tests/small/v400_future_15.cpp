 #include <future>
int main(){ std::vector<std::future<int>> v; for (int i = 0; i < 3; ++i) v.push_back(std::async(std::launch::deferred, [i]{ return i * i; })); int s = 0; for (auto& f : v) s += f.get(); std::cout << s << '\n'; return 0; }
