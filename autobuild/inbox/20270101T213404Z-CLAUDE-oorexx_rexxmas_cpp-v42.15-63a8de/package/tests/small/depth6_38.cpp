 #include <string>
int main(){ using namespace std::string_literals; std::string a = "a\0b"s; std::cout << a.size() << '\n'; return 0; }
