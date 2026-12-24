#include <iostream>
#include <cstddef>
int main() { long a = 8589934593; std::cout << (a & 8589934592) << " " << (a | 1) << " " << (a ^ 1); return 0; }
