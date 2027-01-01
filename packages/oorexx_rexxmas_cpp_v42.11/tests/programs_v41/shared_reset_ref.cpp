#include <bits/stdc++.h>
int main(){ auto u = std::make_shared<int>(7); int& r = *u; u.reset(); std::cout << r; return 0; }
