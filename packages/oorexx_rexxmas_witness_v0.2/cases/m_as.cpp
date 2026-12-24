#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <queue>
#include <memory>
#include <cstdio>
#include <stdexcept>
struct T{int n; T(int k){n=k;} T& operator=(const T&o){n=o.n;std::cout<<"assign";return *this;}}; int main(){T a(1); T b(2); b=a; return 0;}
