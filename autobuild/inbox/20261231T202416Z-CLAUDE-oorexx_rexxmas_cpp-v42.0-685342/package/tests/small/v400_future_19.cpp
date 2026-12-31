 #include <future>
int main(){ auto f = std::async(std::launch::async, []{ throw std::logic_error("late"); return 1; }); std::cout << "b"; try { f.get(); } catch (const std::logic_error& e) { std::cout << e.what() << '\n'; } return 0; }
