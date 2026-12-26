 template<class K,class C=int> class T{ int root=1; public: int h()const{return root;} };
int main(){ T<int> t; std::cout<<t.h(); return 0; }
