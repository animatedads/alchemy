 template<class K,class Cmp=std::less<K>> class T{ struct N{K k; std::unique_ptr<N> l;}; std::unique_ptr<N> root; Cmp cmp; static int height(const std::unique_ptr<N>& t){return t?1+height(t->l):0;} public: int h()const{return height(root);} bool lt(const K& a,const K& b)const{return cmp(a,b);} };
int main(){ T<int> t; std::cout<<t.h()<<t.lt(1,2); return 0; }
