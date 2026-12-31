 #include <iostream>
int main(){ int i = 0; goto in; if (i == 7) { std::cout << 'a'; in: std::cout << 'b'; } else { std::cout << 'c'; } std::cout << '\n'; return 0; }
