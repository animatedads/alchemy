 #include <future>
int main(){ auto f = std::async(std::launch::deferred, []() -> int { throw std::runtime_error("x"); }); try { f.get(); } catch (const std::exception& e) { std::cout << e.what() << '\n'; } return 0; }
