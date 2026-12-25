struct T{ struct N{ std::array<std::unique_ptr<N>,3> k{}; bool e=false; }; std::unique_ptr<N> root=std::make_unique<N>(); void add(const std::string& w){ N* n=root.get(); for(char c:w){ auto& q=n->k[c-'a']; if(!q) q=std::make_unique<N>(); n=q.get(); } n->e=true; } };
int main(){ T t; t.add("ab"); std::cout<<t.root->k[0]->k[1]->e; return 0; }
