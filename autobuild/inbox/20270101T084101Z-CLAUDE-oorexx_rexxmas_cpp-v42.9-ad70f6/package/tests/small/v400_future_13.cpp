 #include <future>
int main(){ std::promise<int> p; auto f = p.get_future(); try { throw std::runtime_error("boom"); } catch (...) { p.set_exception(std::current_exception()); } try { f.get(); } catch (const std::runtime_error& e) { std::cout << e.what() << '\n'; } return 0; }
