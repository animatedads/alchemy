#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
struct G{ int i; G(int k):i(k){} const int* p() const { return &i; } ~G(){} }; int main(){ const int* q=G(4).p(); std::cout<<*q; return 0; }
