#include <bits/stdc++.h>
struct S { int f() const { return 1; } double d; };
int main(){ std::cout<<std::is_same_v<decltype(std::declval<int&>()), int&><<std::is_same_v<decltype(std::declval<int>()), int&&><<std::is_same_v<decltype(std::declval<S>().f()), int><<std::is_same_v<decltype(std::declval<S&>().d), double><<std::is_same_v<decltype(std::declval<const int&>()), const int&><<std::is_same_v<decltype(std::declval<int>() + std::declval<double>()), double>; }
