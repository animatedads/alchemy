int f(int n){ static int c=0; c+=n; return c; } int g(int a,int b=2,int c=3){ return a*100+b*10+c; } int main(){ f(1); f(2); std::cout<<f(3)<<g(1)<<g(1,5)<<g(1,5,6); return 0; }
