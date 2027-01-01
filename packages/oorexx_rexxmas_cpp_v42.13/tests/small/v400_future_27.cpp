 #include <future>
int main(){ struct Job { int n; int operator()() const { return n * 3; } }; Job j{4}; auto f = std::async(std::launch::deferred, j); j.n = 100; std::cout << f.get() << '\n'; return 0; }
