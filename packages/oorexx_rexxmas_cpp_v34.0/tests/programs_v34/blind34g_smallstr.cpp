#include <iostream>
#include <cstring>
#include <utility>
#include <algorithm>
class Str{
  char* p; size_t n;
public:
  Str(const char* s=""):p(new char[std::strlen(s)+1]),n(std::strlen(s)){ std::memcpy(p,s,n+1); }
  Str(const Str& o):p(new char[o.n+1]),n(o.n){ std::copy(o.p,o.p+n+1,p); std::cout<<"[copy]"; }
  Str(Str&& o)noexcept:p(std::exchange(o.p,nullptr)),n(std::exchange(o.n,0)){ std::cout<<"[move]"; }
  Str& operator=(Str o)noexcept{ swap(*this,o); return *this; }
  ~Str(){ delete[] p; }
  friend void swap(Str& a,Str& b)noexcept{ using std::swap; swap(a.p,b.p); swap(a.n,b.n); }
  Str operator+(const Str& o)const{ Str r; delete[] r.p; r.n=n+o.n; r.p=new char[r.n+1]; std::memcpy(r.p,p,n); std::memcpy(r.p+n,o.p,o.n+1); return r; }
  size_t size()const{return n;} const char* c_str()const{return p?p:"(gone)";}
  char& operator[](size_t i){return p[i];}
};
int main(){ Str a("rex"),b("mas"); Str c=a+b; std::cout<<c.c_str()<<c.size()<<"\n"; Str d=c; d[0]='R'; std::cout<<c.c_str()<<d.c_str()<<"\n"; a=std::move(d); std::cout<<a.c_str()<<d.c_str()<<"\n"; b=a; std::cout<<b.c_str()<<b.size()<<"\n"; }
