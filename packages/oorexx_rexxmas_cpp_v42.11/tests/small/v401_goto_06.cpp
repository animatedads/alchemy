 #include <iostream>
int main(){ int n = 0; again: ++n; if (n < 3) goto again; std::cout << n; for (int i = 0; i < 5; ++i) { for (int j = 0; j < 5; ++j) { if (i * j == 6) goto done; } } done: std::cout << 'd' << '\n'; return 0; }
