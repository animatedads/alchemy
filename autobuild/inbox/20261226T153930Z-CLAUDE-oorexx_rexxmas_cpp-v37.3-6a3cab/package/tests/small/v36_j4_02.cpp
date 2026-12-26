 
int main(){ struct N{ int v; }; N* p=nullptr; auto s=[&](N* n){ return n? n->v:0; }; std::cout<<s(p); return 0; }
