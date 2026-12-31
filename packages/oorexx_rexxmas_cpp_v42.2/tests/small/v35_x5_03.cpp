 template<class K> class T{ int root=1; static int height(int t){return t;} public: int h()const{return height(root);} };
int main(){ T<int> t; std::cout<<t.h(); return 0; }
