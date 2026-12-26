 struct N{ std::array<std::unique_ptr<N>,3> k{}; int c=0; }; void w(const N& n,int d){ std::cout<<n.c; for(std::size_t i=0;i<3;++i) if(n.k[i]) w(*n.k[i],d+1); } void g(N& r,int d){ N* n=&r; for(int i=0;i<d;++i){ auto& k=n->k[i]; if(!k) k=std::make_unique<N>(); n=k.get(); } ++n->c; w(r,0); }
int main(){ N r; g(r,2); return 0; }
