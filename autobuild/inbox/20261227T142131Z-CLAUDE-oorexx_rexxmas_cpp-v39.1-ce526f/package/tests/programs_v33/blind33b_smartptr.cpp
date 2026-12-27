#include <iostream>
#include <utility>
template<typename T> class Uniq{ T* p; public: explicit Uniq(T* q=nullptr):p(q){} Uniq(const Uniq&)=delete; Uniq& operator=(const Uniq&)=delete; Uniq(Uniq&& o) noexcept:p(o.p){ o.p=nullptr; } Uniq& operator=(Uniq&& o) noexcept{ if(this!=&o){ delete p; p=o.p; o.p=nullptr; } return *this; } ~Uniq(){ delete p; } T& operator*() const { return *p; } T* operator->() const { return p; } explicit operator bool() const { return p!=nullptr; } };
struct W{ int n; W(int k):n(k){ std::cout<<"W"<<n<<" "; } ~W(){ std::cout<<"w"<<n<<" "; } };
int main(){ Uniq<W> a(new W(1)); { Uniq<W> b(std::move(a)); std::cout<<(a?1:0)<<(b?1:0)<<b->n<<(*b).n<<" "; a=Uniq<W>(new W(2)); a=std::move(b); std::cout<<(b?1:0)<<" "; } std::cout<<a->n<<" "; return 0; }
