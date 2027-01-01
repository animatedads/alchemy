 #include <string>
int main(){ std::string a = "a\0b"; std::cout << a.size() << '\n'; return 0; }
