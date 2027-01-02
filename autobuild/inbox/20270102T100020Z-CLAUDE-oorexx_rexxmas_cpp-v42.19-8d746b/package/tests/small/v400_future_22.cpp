 #include <future>
int main(){ auto f = std::async(std::launch::deferred, [](std::string s, int n){ std::string r; while (n--) r += s; return r; }, "ab", 3); std::cout << f.get().size() << '\n'; return 0; }
