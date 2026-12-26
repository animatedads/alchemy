 template<class K> class T{ struct N{K k; std::unique_ptr<N> l;}; std::unique_ptr<N> root; static int height(const std::unique_ptr<N>& t){return t?1+height(t->l):0;} public: int h()const{return height(root);} };
int main(){ T<int> t; std::cout<<t.h(); return 0; }
