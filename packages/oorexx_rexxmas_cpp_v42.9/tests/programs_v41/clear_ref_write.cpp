#include <bits/stdc++.h>
int main(){ std::vector<int> v{1,2}; int& r = v[1]; v.clear(); r = 5; return 0; }
