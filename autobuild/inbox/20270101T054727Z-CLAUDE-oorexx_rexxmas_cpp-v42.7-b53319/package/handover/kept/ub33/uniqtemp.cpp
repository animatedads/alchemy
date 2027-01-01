#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
struct R{ int i; R(int k):i(k){} }; int main(){ R* q=std::make_unique<R>(5).get(); std::cout<<q->i; return 0; }
