struct N{ int x=1; };
int main(){ std::unique_ptr<N> a; auto& k=a; if(!k) k=std::make_unique<N>(); N* n=k.get(); n->x=3; std::cout<<a->x; return 0; }
