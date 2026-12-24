#include <iostream>
int main() { int a = 10205; short b = ((a + 0) - (a | a)); int c = b; std::cout << c << (c - 1); return 0; }
