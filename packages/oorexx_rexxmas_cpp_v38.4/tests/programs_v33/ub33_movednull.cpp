#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
struct R{ int i; R(int k):i(k){} }; int main(){ auto p=std::make_unique<R>(5); auto q=std::move(p); std::cout<<p->i; return 0; }
