 void f(const std::string& s) { std::cout << s.size(); }
int main(){ f("a\0b"); std::cout << std::string("k\0").size() << (std::string("a\0b") == "a") << std::string("x\0y").c_str() << "p\0q" << "\n"; return 0; }
