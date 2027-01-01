 #include <iostream>
int main(){ int i = 0; goto in; for (i = 5; i < 8; ++i) { in: std::cout << i; } std::cout << '\n'; return 0; }
