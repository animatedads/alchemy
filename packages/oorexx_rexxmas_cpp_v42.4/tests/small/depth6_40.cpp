 #include <cstring>
int main(){ char raw[] = "a\0b"; std::cout << sizeof(raw) << std::strlen(raw) << raw[2] << '\n'; return 0; }
