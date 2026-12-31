 #include <tuple>
int main(){ auto t = std::make_tuple(1, std::string("a"), 2.5); std::cout << std::apply([](int i, const std::string& s, double d){ return i + s.size() + d; }, t) << std::tuple_size<decltype(t)>::value << '\n'; return 0; }
