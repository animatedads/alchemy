 #include <string>
int main(){ std::cout << (std::string("a\0b", 3) == std::string("a\0b", 3)) << std::string("a\0b").size() << R"(x\n"y")" << '\n'; return 0; }
