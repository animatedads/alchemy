int a(int x){return x;}int main(){int (*f)(int)=a;unsigned char *p=(unsigned char*)&f;p[0]=42;return f(1);}
