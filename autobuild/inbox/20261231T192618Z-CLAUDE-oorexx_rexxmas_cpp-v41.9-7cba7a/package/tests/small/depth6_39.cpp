 #include <string>
int main(){ std::string a("a\0b", 3); std::cout << a.size() << (a == std::string("a\0b", 3)) << (int)a[1] << '\n'; return 0; }
