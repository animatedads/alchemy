#include <iostream>
#include <initializer_list>
#include <memory>
#include <iterator>
#include <algorithm>
template<class T> class List{
  struct Node{ T v; std::unique_ptr<Node> next; };
  std::unique_ptr<Node> head; Node* tail=nullptr; size_t n=0;
public:
  class iterator{ Node* p; public: using iterator_category=std::forward_iterator_tag; using value_type=T; using difference_type=std::ptrdiff_t; using pointer=T*; using reference=T&;
    explicit iterator(Node* q=nullptr):p(q){} T& operator*()const{return p->v;} T* operator->()const{return &p->v;} iterator& operator++(){p=p->next.get();return *this;} iterator operator++(int){auto t=*this;++*this;return t;} bool operator==(const iterator& o)const{return p==o.p;} bool operator!=(const iterator& o)const{return p!=o.p;} };
  List(std::initializer_list<T> l){ for(const T& x:l) push_back(x); }
  void push_back(T x){ auto q=std::make_unique<Node>(Node{std::move(x),nullptr}); Node* r=q.get(); if(tail) tail->next=std::move(q); else head=std::move(q); tail=r; ++n; }
  void reverse(){ std::unique_ptr<Node> prev; tail=head.get(); while(head){ auto nx=std::move(head->next); head->next=std::move(prev); prev=std::move(head); head=std::move(nx);} head=std::move(prev); }
  iterator begin(){return iterator(head.get());} iterator end(){return iterator();} size_t size()const{return n;}
};
int main(){ List<int> l{1,2,3,4}; l.push_back(5); l.reverse(); for(int& x:l) x*=x; for(auto it=l.begin();it!=l.end();it++) std::cout<<*it<<' '; std::cout<<l.size()<<' '<<std::count_if(l.begin(),l.end(),[](int x){return x%2;})<<'\n'; }
