#include <iostream>
int main(){ unsigned long* p = new unsigned long[2]; p[0] = 1; p[1] = 2; std::cout << int(p[0] + p[1]); delete[] p; int n = 3; unsigned long* q = new unsigned long[n](); std::cout << int(q[2]); delete[] q; unsigned long* r = new unsigned long[2]{5, 6}; std::cout << int(r[1]) << sizeof(unsigned long); delete[] r; }
