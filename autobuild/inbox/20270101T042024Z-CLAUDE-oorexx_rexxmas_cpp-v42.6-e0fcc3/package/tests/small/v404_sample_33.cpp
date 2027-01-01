 #include <iostream>
int main(){ long long big = 1LL << 40; unsigned u = -1; int i = 7 / 2 * 2 + 7 % 3; double d = 7 / 2 + 7 / 2.0; char c = 'a' + 2; std::cout << big << u << i << d << c << (5 > 3 ? "y" : "n") << (i << 2 | 1) << (~i & 0xff) << '\n'; return 0; }
