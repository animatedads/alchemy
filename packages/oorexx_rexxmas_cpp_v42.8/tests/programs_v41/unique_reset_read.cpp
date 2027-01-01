#include <bits/stdc++.h>
int main(){ auto u = std::make_unique<int>(7); int* p = u.get(); u.reset(); std::cout << *p; return 0; }
