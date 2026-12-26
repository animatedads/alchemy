 struct V{ int n=0; template<class... A> void add(A&&... a){ n+=sizeof...(a); } void add(int a,int b){ n+=100; } };
int main(){ V v; v.add(1,2); v.add(std::string("k"),3); v.add(); std::cout<<v.n; return 0; }
