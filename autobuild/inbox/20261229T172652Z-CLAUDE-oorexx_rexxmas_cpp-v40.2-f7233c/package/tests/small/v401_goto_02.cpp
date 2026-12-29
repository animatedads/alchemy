 #include <iostream>
int main(){ int i = 0; goto in; while (i < 3) { std::cout << 'a'; in: std::cout << i; ++i; } std::cout << '\n'; return 0; }
