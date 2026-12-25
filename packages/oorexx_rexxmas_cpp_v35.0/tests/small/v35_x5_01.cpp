 template<class K,class Cmp=std::less<K>> class T{ Cmp cmp; public: bool lt(const K& a,const K& b)const{return cmp(a,b);} };
int main(){ T<int> t; std::cout<<t.lt(1,2); return 0; }
