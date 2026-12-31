 #include <future>
int main(){ try { auto f = std::async(std::launch::deferred, [](int d) { if (d == 0) throw std::invalid_argument("zero"); return 10 / d; }, 0); std::cout << "made "; std::cout << f.get(); } catch (const std::invalid_argument& e) { std::cout << e.what() << '\n'; } return 0; }
