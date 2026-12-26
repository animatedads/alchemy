 template<class T> class L { struct Node { T v; std::unique_ptr<Node> next; }; std::unique_ptr<Node> h; public: void push(T x){ h=std::unique_ptr<Node>(new Node{x,std::move(h)}); } T sum() const { T t{}; for(Node* p=h.get();p;p=p->next.get()) t+=p->v; return t; } };
int main(){ L<int> l; l.push(3); l.push(4); std::cout<<l.sum(); return 0; }
