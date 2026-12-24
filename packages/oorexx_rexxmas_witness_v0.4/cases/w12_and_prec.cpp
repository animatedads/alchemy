#include <iostream>
int main() { long a = -98; short b = -102; unsigned long c = ((a & b) < 2); std::cout << c; return 0; }
