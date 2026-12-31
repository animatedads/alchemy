#include <iostream>
template<int N> struct F{ static const int v=N*F<N-1>::v; };
template<> struct F<0>{ static const int v=1; };
struct K{ static const int size=7; static constexpr double r=2.5; int a() const { return size*2; } };
int main(){ std::cout<<F<4>::v<<" "<<F<0>::v<<" "<<K::size<<" "<<K::r<<" "<<K().a()<<"\n"; return 0; }
