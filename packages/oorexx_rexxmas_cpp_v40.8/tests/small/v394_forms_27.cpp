int main(){ std::string s = "abc"; std::span<char> sp(s); sp[0] = 'X'; std::cout << s << sp.size(); std::span<const char> c(s); for (char ch : c) std::cout << ch; std::cout << c.back(); return 0; }
