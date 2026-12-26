#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
struct R{ int i; R(int k):i(k){} }; int main(){ R* q; { auto p=std::make_unique<R>(5); q=p.get(); } std::cout<<q->i; return 0; }
