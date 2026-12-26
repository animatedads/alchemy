#include <iostream>
#include <string>
#include <utility>
struct B{ std::string s; B(std::string x):s(std::move(x)){} B(const B& o):s(o.s+"c"){} B(B&& o):s(std::move(o.s)){ s+="m"; } };
struct D:B{ int k; D(std::string x,int n):B(x),k(n){} };
struct E:B{ int k; E(int n):B("e"),k(n){} E(const E& o):B(o),k(o.k+1){} E(E&& o):B(std::move(o)),k(o.k+10){} };
int main(){ D a("d",1); D b=a; D c=std::move(b); std::cout<<a.s<<" "<<b.s<<"| "<<c.s<<c.k<<" "; E e(1); E f=e; E g=std::move(f); std::cout<<e.s<<e.k<<" "<<f.s<<"| "<<g.s<<g.k<<"\n"; return 0; }
