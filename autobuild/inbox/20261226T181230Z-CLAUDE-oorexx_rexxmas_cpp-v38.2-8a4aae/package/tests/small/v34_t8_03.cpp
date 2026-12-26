int main(){ int x=3; int* p=&x; int* q=std::exchange(p,nullptr); std::cout<<*q<<(p==nullptr)<<(p?1:0); return 0; }
