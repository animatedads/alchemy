#include <bits/stdc++.h>
int main(){ std::vector<int> v{1}; int* r = &v[0]; v.push_back(2); *r = 9; std::cout << v[0]; return 0; }
