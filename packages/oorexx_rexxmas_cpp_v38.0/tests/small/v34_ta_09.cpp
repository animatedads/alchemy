 template<class T> class L{ public: struct Node{T v; std::unique_ptr<Node> next;}; std::unique_ptr<Node> head; void push(T x){ auto q=std::make_unique<Node>(Node{std::move(x),nullptr}); q->next=std::move(head); head=std::move(q);} };
int main(){ L<int> l; l.push(1); l.push(2); std::cout<<l.head->next->v; return 0; }
