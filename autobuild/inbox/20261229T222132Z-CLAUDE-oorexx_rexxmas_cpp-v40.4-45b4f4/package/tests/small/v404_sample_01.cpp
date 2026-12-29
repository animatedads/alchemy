 #include <variant>
int main(){ std::variant<int, std::string> v = 4; auto p = std::get_if<std::string>(&v); auto q = std::get_if<int>(&v); std::cout << p << (p == nullptr) << *q << (q ? 1 : 0); if (auto s = std::get_if<std::string>(&v)) std::cout << "s"; else std::cout << "n"; int* z = nullptr; std::cout << z << '\n'; return 0; }
