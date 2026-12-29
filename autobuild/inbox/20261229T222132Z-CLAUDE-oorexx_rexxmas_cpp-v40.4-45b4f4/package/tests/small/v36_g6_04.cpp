 struct T{ struct N{ std::unique_ptr<N> k; int c=0; }; N root; void add(){ N* n=&root; auto& k=n->k; if(!k) k=std::make_unique<N>(); n=k.get(); ++n->c; } int w() const { const N* n=&root; return n->k->c; } };
int main(){ T t; for(int i=0;i<3;++i) t.add(); std::cout<<t.w(); return 0; }
