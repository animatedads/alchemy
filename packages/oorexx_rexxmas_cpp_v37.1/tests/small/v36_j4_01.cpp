 
int main(){ struct N{ int v; N* l=nullptr; }; N c{3}, d{4}, r{1,&c}; std::cout<<r.l->v; return 0; }
