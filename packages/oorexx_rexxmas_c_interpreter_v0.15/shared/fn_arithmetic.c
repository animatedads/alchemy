int a(int x){return x;}int main(){int (*f)(int)=a;f++;return 0;}
