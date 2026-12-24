#include <iostream>
int main() { long a = -98; unsigned char u = 1; short b = ((a + u) - 5); std::cout << b << " " << (a & b); return 0; }
