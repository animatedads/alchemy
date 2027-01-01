 #include <iostream>
int main(){ int x; goto L; { int y; L: y = 3; x = y + 1; std::cout << x; } std::cout << '\n'; return 0; }
