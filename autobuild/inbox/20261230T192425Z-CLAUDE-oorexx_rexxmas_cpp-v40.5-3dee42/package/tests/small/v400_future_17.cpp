 std::future<int> work(int n) { return std::async(std::launch::deferred, [n]{ return n * 2; }); }
int main(){ std::cout << work(4).get() << '\n'; return 0; }
