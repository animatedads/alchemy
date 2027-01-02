 #include <cstring>
int main(){ const char* p = "ab\0cd"; std::string s(p); std::string_view v = "ab\0cd"; std::string_view w("ab\0cd", 5); std::cout << s.size() << v.size() << w.size() << std::strlen(p) << sizeof("ab\0cd") << '\n'; return 0; }
