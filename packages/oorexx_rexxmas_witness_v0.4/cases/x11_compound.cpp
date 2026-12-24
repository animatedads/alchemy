#include <iostream>
#include <cstddef>
int main() { unsigned long h = 5381; h ^= 8589934592ul; h *= 33; std::cout << h; return 0; }
