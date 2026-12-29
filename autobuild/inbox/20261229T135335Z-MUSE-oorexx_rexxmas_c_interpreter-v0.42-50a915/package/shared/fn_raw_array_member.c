struct S{int (*p[2])(int);};int f(int x){return x+1;}int main(){struct S a;a.p[0]=f;return a.p[0](4);}
