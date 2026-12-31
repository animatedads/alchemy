 int dbl(int x){ return 2*x; } int ap(int(*f)(int),int x){ return f(x)+1; }
int main(){ int a[3]={1,2,3}; int (&r)[3]=a; int* p=a; int** pp=&p; ++*pp; std::cout<<*p<<r[2]<<p[-1]<<*(p+1)<<(p-a)<<(&a[2]-p); const int* q=&a[0]; q++; std::cout<<*q++<<*q; int (*fp)(int)=dbl; std::cout<<fp(4)<<(*fp)(5)<<ap(dbl,6); return 0; }
