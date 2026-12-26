#include <iostream>
int main(){ long long* p = new long long[2]; p[0] = 1; p[1] = 2; std::cout << int(p[0] + p[1]); delete[] p; int n = 3; long long* q = new long long[n](); std::cout << int(q[2]); delete[] q; long long* r = new long long[2]{5, 6}; std::cout << int(r[1]) << sizeof(long long); delete[] r; }
