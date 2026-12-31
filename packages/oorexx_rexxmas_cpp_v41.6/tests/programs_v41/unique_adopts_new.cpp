#include <bits/stdc++.h>
int main(){ int* p = new int(7); { std::unique_ptr<int> u(p); } std::cout << *p; return 0; }
