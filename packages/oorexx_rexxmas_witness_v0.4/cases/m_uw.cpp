#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <queue>
#include <memory>
#include <cstdio>
#include <stdexcept>
struct D{int n; D(int k){n=k;} ~D(){std::cout<<"d"<<n;}}; int main(){try{D c(3); throw 5;}catch(int x){std::cout<<"x";} return 0;}
