 #include <iostream>
int main(){ auto f = [](int n) { int i = 0; goto in; while (i < n) { in: ++i; } return i; }; std::cout << f(3) << '\n'; return 0; }
