#include <iostream>
int main(){ unsigned char* p = new unsigned char[2]; p[0] = 1; p[1] = 2; std::cout << int(p[0] + p[1]); delete[] p; int n = 3; unsigned char* q = new unsigned char[n](); std::cout << int(q[2]); delete[] q; unsigned char* r = new unsigned char[2]{5, 6}; std::cout << int(r[1]) << sizeof(unsigned char); delete[] r; }
