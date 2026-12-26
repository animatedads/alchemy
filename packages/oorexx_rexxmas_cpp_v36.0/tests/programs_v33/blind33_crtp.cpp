#include <iostream>
template<typename D> struct Cmp{ friend bool operator>(const D& a,const D& b){ return b<a; } bool same(const D& o) const { const D& me=static_cast<const D&>(*this); return !(me<o)&&!(o<me); } };
struct Len:Cmp<Len>{ int cm; Len(int c):cm(c){} friend bool operator<(const Len& a,const Len& b){ return a.cm<b.cm; } };
template<typename T> struct Traits{ static const char* name(){ return "?"; } }; template<> struct Traits<int>{ static const char* name(){ return "int"; } }; template<> struct Traits<double>{ static const char* name(){ return "double"; } };
template<typename T> void who(T){ std::cout<<Traits<T>::name()<<" "; }
int main(){ Len a(3),b(5); std::cout<<(b>a)<<a.same(b)<<a.same(Len(3))<<" "; who(1); who(2.5); who('c'); std::cout<<"\n"; return 0; }
