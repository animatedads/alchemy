 #include <iostream>
int main(){ int i = 0, s = 0; goto in; for (; i < 3; ++i) { s += 100; in: s += i; if (s > 1000) break; continue; } std::cout << s << i << '\n'; int a = 0; while (a < 2) { ++a; goto skip; { a += 50; skip: a += 0; } } std::cout << a << '\n'; return 0; }
