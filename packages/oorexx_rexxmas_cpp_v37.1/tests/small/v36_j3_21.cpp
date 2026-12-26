 
int main(){ struct N{ int v; N* l=nullptr; N* r=nullptr; }; N c{3}, d{4}, r{1,&c,&d}; std::function<int(N*)> s=[&](N* n){ return n? n->v+s(n->l)+s(n->r):0; }; std::cout<<s(&r); return 0; }
