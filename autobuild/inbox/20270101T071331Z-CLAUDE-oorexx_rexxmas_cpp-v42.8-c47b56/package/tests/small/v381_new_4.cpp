#include <iostream>
int main(){ short* p = new short[2]; p[0] = 1; p[1] = 2; std::cout << int(p[0] + p[1]); delete[] p; int n = 3; short* q = new short[n](); std::cout << int(q[2]); delete[] q; short* r = new short[2]{5, 6}; std::cout << int(r[1]) << sizeof(short); delete[] r; }
