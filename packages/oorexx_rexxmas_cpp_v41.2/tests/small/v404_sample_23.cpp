 #include <variant>
int main(){ std::optional<int> o; std::cout << o.value_or(7); o = 3; std::cout << *o << o.has_value(); std::variant<int, std::string> v = "s"; std::visit([](auto&& x){ std::cout << x; }, v); v = 4; std::cout << std::get<int>(v) << v.index() << std::get_if<std::string>(&v) << '\n'; return 0; }
