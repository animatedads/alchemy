int a(long x){return x;}int main(){int (*f)(int)=a;return f(1);}
