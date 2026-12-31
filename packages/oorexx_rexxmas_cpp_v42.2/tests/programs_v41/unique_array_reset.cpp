#include <bits/stdc++.h>
int main(){ auto u = std::make_unique<int[]>(3); int* p = u.get(); u.reset(); std::cout << p[0]; return 0; }
