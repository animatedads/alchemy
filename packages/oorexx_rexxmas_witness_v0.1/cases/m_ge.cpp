#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <queue>
#include <memory>
#include <cstdio>
#include <stdexcept>
int g(int x){ if(x>0){return 1;}else{return 2;} } int main(){std::cout<<g(1)<<g(-1); return 0;}
