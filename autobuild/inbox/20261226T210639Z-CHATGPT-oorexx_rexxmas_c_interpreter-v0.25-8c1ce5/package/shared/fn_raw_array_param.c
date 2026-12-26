int f(int x){return x+1;}int go(int (*a[2])(int)){return a[1](4);}int main(){int (*p[2])(int)={f,f};return go(p);}
