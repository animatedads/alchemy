#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <queue>
#include <memory>
#include <cstdio>
#include <stdexcept>
int main(){try{throw std::runtime_error("bad");}catch(const std::exception&e){std::cout<<e.what();} return 0;}
