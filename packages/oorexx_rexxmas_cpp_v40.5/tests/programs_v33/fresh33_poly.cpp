#include <iostream>
struct Base{ int id; Base(int k):id(k){ hello(); } virtual void hello() const { std::cout<<"B"<<id<<" "; } virtual Base* clone() const { return new Base(*this); } virtual ~Base(){ std::cout<<"~B"<<id<<" "; } };
struct Der:Base{ int extra; Der(int k):Base(k),extra(k*2){ hello(); } void hello() const override { std::cout<<"D"<<extra<<" "; } Der* clone() const override { return new Der(*this); } ~Der() override { std::cout<<"~D "; } };
void show(Base b){ b.hello(); }
int main(){ Der d(3); Base* p=d.clone(); p->hello(); show(d); delete p; Base& r=d; r.hello(); std::cout<<"\n"; return 0; }
