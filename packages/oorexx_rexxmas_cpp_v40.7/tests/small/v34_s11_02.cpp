struct N{ int x=1; };
int main(){ std::array<std::unique_ptr<N>,3> a{}; auto& k=a['c'-'a']; if(!k) k=std::make_unique<N>(); N* n=k.get(); n->x=3; std::cout<<a[2]->x<<bool(a[0]); return 0; }
