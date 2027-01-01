 #include <any>
int main(){ std::any a = 5; a = std::string("x"); std::cout << std::any_cast<std::string>(a) << a.has_value() << (a.type() == typeid(std::string)) << '\n'; try { std::any_cast<int>(a); } catch (const std::bad_any_cast&) { std::cout << "bad\n"; } return 0; }
