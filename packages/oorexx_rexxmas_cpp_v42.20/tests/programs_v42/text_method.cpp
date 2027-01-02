#include <iostream>
#include <string>
#include <string_view>
#include <utility>
struct N{ std::string n; std::string get() const { return n; } };
int main(){ N a{"abc"}; const char* p=a.get().c_str(); std::cout<<p[0]; }
