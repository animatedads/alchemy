#include <iostream>
int main() { unsigned long a = 1; std::cout << ((a >> (7 & 7)) << (a & 7)); return 0; }
