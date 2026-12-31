 #include <iostream>
int main(){ int i = 0; goto in; { std::cout << 'a'; in: std::cout << 'b'; } std::cout << '\n'; return 0; }
