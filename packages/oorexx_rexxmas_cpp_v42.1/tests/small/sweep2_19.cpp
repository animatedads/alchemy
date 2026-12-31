 int memcmp_like(int a) { return a + 1; } std::string puts_twice(const std::string& s) { return s + s; }
int main(){ int strcat = 3, malloc = 4, free = 5, assert_ = 6, puts = 7; std::cout << strcat + malloc + free + assert_ + puts << memcmp_like(1) << puts_twice("a") << '\n'; return 0; }
