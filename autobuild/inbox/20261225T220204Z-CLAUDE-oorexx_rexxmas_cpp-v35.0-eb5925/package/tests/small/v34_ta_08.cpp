 struct N{int v; std::unique_ptr<N> next;};
int main(){ auto q=std::make_unique<N>(N{3,nullptr}); q->next=std::make_unique<N>(N{4,nullptr}); std::cout<<q->next->v; N* r=q.get(); std::cout<<r->next.get()->v<<(r->next->next?1:0); return 0; }
