 struct N{ std::array<std::unique_ptr<N>,3> k{}; int c=0; };
int main(){ N r; r.k[1]=std::make_unique<N>(); r.k[1]->c=5; const N* n=&r; n=n->k[1].get(); std::cout<<n->c; for(int i=0;i<3;++i) if(r.k[i]) std::cout<<i; const N& m=r; for(int i=0;i<3;++i) if(m.k[i]) std::cout<<m.k[i]->c; return 0; }
