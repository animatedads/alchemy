int a(int x){return x+2;}int (*f)(int)=a;int main(){return f(5);}
