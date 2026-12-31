#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
std::function<int()> mk(){ int x=5; return [&x]{ return x; }; } int main(){ auto f=mk(); std::cout<<f(); return 0; }
