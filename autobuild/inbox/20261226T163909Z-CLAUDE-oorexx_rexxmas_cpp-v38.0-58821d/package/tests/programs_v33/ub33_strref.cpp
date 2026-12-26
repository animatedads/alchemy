#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <optional>
const std::string& pick(const std::string& a){ return a; } int main(){ const std::string& s=pick(std::string("temp")+"x"); std::cout<<s; return 0; }
