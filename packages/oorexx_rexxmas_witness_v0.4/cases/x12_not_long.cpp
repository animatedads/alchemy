#include <iostream>
#include <cstddef>
int main() { long a = 5000000000; std::cout << ~a << " " << (~0L & a); return 0; }
