 #include <future>
int main(){ std::packaged_task<int()> t([]() -> int { throw std::runtime_error("bad"); }); auto f = t.get_future(); t(); try { f.get(); } catch (const std::exception& e) { std::cout << e.what() << '\n'; } return 0; }
