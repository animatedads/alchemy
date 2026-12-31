#include <iostream>
#include <memory>
struct Node{ int v; std::unique_ptr<Node> next; Node(int k,std::unique_ptr<Node> n):v(k),next(std::move(n)){} ~Node(){ std::cout<<"~"<<v; } };
struct List{ std::unique_ptr<Node> head; int count=0; void push(int k){ head=std::make_unique<Node>(k,std::move(head)); count++; } int pop(){ int v=head->v; head=std::move(head->next); count--; return v; } int sum() const { int s=0; for(Node* p=head.get();p;p=p->next.get()) s+=p->v; return s; } };
int main(){ List l; for(int i=1;i<=4;i++) l.push(i*10); std::cout<<l.sum()<<" "; std::cout<<l.pop()<<" "<<l.count<<" "<<l.sum()<<"\n"; return 0; }
