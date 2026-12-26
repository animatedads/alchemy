int a(int x){return x;}int b(int x){return x;}int main(){int (*f)(int)=a;return f==&a && f!=b && f!=0;}
