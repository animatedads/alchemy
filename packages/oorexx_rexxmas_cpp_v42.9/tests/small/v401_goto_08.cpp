 #include <iostream>
int main(){ int i = 0; if (i == 0) goto skip; std::cout << 'a'; skip: { int k = 5; std::cout << k; } std::cout << '\n'; return 0; }
