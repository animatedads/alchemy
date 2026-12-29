 
int main(){ int i=5; auto f=[i]()mutable{ return ++i; }; auto g=f; std::cout<<f()<<f()<<g()<<i; auto h=[&i]{ return ++i; }; std::cout<<h()<<i; auto k=[j=i*2,&i]{ return j+i; }; i=0; std::cout<<k(); return 0; }
