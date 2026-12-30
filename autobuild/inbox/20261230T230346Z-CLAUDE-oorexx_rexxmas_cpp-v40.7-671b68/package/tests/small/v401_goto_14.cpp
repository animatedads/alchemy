 #include <iostream>
int main(){ int k = 0; goto e; if (k) { std::cout << 't'; } else { std::cout << 'x'; e: std::cout << 'e'; } std::cout << '\n'; int c = 0; top: if (c < 2) { ++c; if (c == 1) goto inner; while (c < 5) { c += 2; inner: std::cout << c; } goto top; } std::cout << c << '\n'; return 0; }
