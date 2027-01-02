 #include <variant>
int main(){ std::variant<int, std::string> v = "s"; std::cout << std::holds_alternative<std::string>(v) << std::holds_alternative<int>(v) << '\n'; return 0; }
