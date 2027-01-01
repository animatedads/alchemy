 #include <cstring>
int main(){ char raw[] = "a\0b"; std::string z(raw, 3); std::string y(raw); std::cout << z.size() << y.size() << '\n'; return 0; }
