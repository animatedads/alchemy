 #include <iostream>
int main(){ int n = 0; goto a; do { ++n; a: n += 2; if (n > 20) goto b; } while (n < 10); b: std::cout << n << '\n'; int m = 0; do { goto c; m = 99; c: ++m; } while (m < 3); std::cout << m << '\n'; return 0; }
