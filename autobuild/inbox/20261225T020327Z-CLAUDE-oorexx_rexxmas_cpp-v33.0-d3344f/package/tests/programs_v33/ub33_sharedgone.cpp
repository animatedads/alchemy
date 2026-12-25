#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
struct R{ int i; R(int k):i(k){} }; int main(){ auto p=std::make_shared<R>(5); R& r=*p; p.reset(); std::cout<<r.i; return 0; }
