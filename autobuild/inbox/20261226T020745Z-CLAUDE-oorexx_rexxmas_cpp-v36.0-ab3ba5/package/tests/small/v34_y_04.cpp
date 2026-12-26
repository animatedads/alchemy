int main(){ int d[2]={1,2}; int* p=d; d[0]=7; std::cout<<*p<<(p==d)<<(d==p)<<(p==&d[0]); int* q=d+2; std::cout<<(q-d)<<(q==d+2); return 0; }
