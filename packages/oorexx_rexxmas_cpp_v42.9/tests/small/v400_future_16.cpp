 #include <future>
int main(){ int x = 1; auto f = std::async(std::launch::deferred, [](int v){ return v; }, x); x = 5; auto g = std::async(std::launch::deferred, [](int& v){ return ++v; }, std::ref(x)); std::cout << f.get() << g.get() << x << '\n'; return 0; }
