 struct B{ virtual ~B()=default; virtual int n() const=0; }; struct D1:B{ int n() const override{return 1;} }; struct D2:B{ int n() const override{return 2;} }; template<class... T> void add(std::vector<std::unique_ptr<B>>& v){ (v.push_back(std::make_unique<T>()),...); }
int main(){ std::vector<std::unique_ptr<B>> v; add<D1,D2>(v); for(auto& p:v) std::cout<<p->n(); return 0; }
