 #include <cstring>
int main(){ char raw[] = "a\0b"; std::string z(raw, 3); std::cout << z.size() << std::strlen(raw) << sizeof(raw) << '\n'; return 0; }
