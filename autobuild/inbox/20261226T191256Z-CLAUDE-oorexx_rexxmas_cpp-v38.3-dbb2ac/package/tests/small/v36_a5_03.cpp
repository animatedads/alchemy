 template<class C> C g(C x){ C t{}; t+=x; return t; }
int main(){ std::cout<<g<std::string>("x").size()<<g<char>('c'); return 0; }
