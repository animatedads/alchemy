 struct N{ int v; }; 
int main(){ N c{1}; auto s=[](N* n){ return n?1:0; }; std::cout<<s(&c); return 0; }
