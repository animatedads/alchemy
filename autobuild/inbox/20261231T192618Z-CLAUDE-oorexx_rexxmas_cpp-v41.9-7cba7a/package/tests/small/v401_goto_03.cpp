 #include <iostream>
int main(){ int i = 0; goto in; do { std::cout << 'a'; in: std::cout << i; ++i; } while (i < 3); std::cout << '\n'; return 0; }
