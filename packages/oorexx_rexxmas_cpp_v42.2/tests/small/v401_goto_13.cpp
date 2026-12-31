 #include <iostream>
int main(){ int i = 0, n = 0; goto mid; for (i = 0; i < 3; ++i) { for (int j = 0; j < 2; ++j) { ++n; } mid: n += 10; } std::cout << i << n << '\n'; return 0; }
