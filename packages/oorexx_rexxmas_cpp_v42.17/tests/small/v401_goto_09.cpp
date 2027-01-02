 #include <iostream>
int main(){ int i = 0; loop: if (i < 3) { std::cout << i; ++i; goto loop; } std::cout << '\n'; int j = 0; while (true) { while (true) { if (++j > 2) goto fin; } } fin: std::cout << j << '\n'; return 0; }
