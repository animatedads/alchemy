 struct B{ int k; }; B& add(std::list<std::unique_ptr<B>>& l,int k){ auto p=std::make_unique<B>(B{k}); B& r=*p; l.push_back(std::move(p)); return r; }
int main(){ std::list<std::unique_ptr<B>> l; B& r=add(l,3); r.k++; std::cout<<l.front()->k; return 0; }
