#include <concepts>
#include <iostream>
#include <iterator>
#include <memory>
#include <utility>
#include <initializer_list>
#include <algorithm>
template<class T> class List{ struct Node{ T v; std::unique_ptr<Node> next; Node* prev=nullptr; template<class... A> explicit Node(A&&... a):v(std::forward<A>(a)...){} }; std::unique_ptr<Node> head; Node* tail=nullptr; std::size_t n=0;
public: template<bool C> class It{ friend class List; using P=std::conditional_t<C,const Node*,Node*>; P p=nullptr; public: using iterator_category=std::forward_iterator_tag; using value_type=T; using difference_type=std::ptrdiff_t; using reference=std::conditional_t<C,const T&,T&>; using pointer=std::conditional_t<C,const T*,T*>; It()=default; explicit It(P q):p(q){} reference operator*() const {return p->v;} pointer operator->() const {return &p->v;} It& operator++(){p=p->next.get(); return *this;} It operator++(int){It t=*this; ++*this; return t;} bool operator==(const It&) const=default; };
 using iterator=It<false>; using const_iterator=It<true>; List()=default; List(std::initializer_list<T> l){ for(auto& x:l) push_back(x); } List(const List& o){ for(auto& x:o) push_back(x); } List(List&& o) noexcept:head(std::move(o.head)),tail(std::exchange(o.tail,nullptr)),n(std::exchange(o.n,0)){} List& operator=(List o) noexcept { swap(o); return *this; } ~List(){ while(head) head=std::move(head->next); }
 void swap(List& o) noexcept { using std::swap; swap(head,o.head); swap(tail,o.tail); swap(n,o.n); }
 template<class... A> T& emplace_back(A&&... a){ auto u=std::make_unique<Node>(std::forward<A>(a)...); u->prev=tail; Node* raw=u.get(); if(tail) tail->next=std::move(u); else head=std::move(u); tail=raw; ++n; return raw->v; } void push_back(const T& x){emplace_back(x);} 
 iterator begin(){return iterator(head.get());} iterator end(){return iterator();} const_iterator begin() const {return const_iterator(head.get());} const_iterator end() const {return const_iterator();} std::size_t size() const {return n;} 
 template<std::predicate<const T&> P> std::size_t remove_if(P pr){ std::size_t k=0; Node* c=head.get(); while(c){ Node* nx=c->next.get(); if(pr(std::as_const(c->v))){ std::unique_ptr<Node>& own=c->prev?c->prev->next:head; if(nx) nx->prev=c->prev; else tail=c->prev; own=std::move(c->next); --n; ++k; } c=nx; } return k; } };
struct Loud{ int i; Loud(int k):i(k){std::cout<<"+"<<i;} Loud(const Loud& o):i(o.i){std::cout<<"c"<<i;} ~Loud(){std::cout<<"-"<<i;} };
int main(){ List<int> a{5,3,8,1,8}; auto b=a; std::cout<<b.remove_if([](int x){return x==8;})<<b.size(); for(int x:b) std::cout<<' '<<x; *std::find(a.begin(),a.end(),3)=30; std::cout<<' '<<*std::max_element(a.begin(),a.end())<<std::distance(a.begin(),a.end())<<std::count(a.begin(),a.end(),8)<<'\n'; List<int> c; c=std::move(a); std::cout<<a.size()<<c.size()<<'\n'; { List<Loud> l; l.emplace_back(1); l.emplace_back(2); List<Loud> m=l; m.remove_if([](const Loud& x){return x.i==1;}); std::cout<<"|"; } std::cout<<'\n'; }
