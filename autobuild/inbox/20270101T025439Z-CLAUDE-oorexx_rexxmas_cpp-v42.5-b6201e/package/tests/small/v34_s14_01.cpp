struct S{ int k; };
int main(){ int x=9,*p=&x,y=7; std::cout<<y/2<<sizeof(y)<<*p; char *c=nullptr,d='z'; std::cout<<d<<sizeof(d); double e=1,&f=e,g=f/2; std::cout<<g; for(int i=0,*q=&x;i<2;++i) std::cout<<*q+i; const int a=1,b=a+1; std::cout<<b; S s{1},*t=&s; std::cout<<t->k; return 0; }
