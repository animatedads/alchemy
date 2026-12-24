#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <queue>
#include <memory>
#include <cstdio>
#include <stdexcept>
int main(){std::shared_ptr<int> a=std::make_shared<int>(1); auto b=a; std::cout<<a.use_count(); return 0;}
