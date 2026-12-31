 struct N{ int v; }; constexpr int c1=4;
int main(){ N c{1}; auto s=[](N* n){ return n?c1:0; }; std::cout<<s(&c); return 0; }
