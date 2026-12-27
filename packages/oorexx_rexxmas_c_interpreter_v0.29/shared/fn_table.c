typedef int (*Op)(int);int a(int x){return x+1;}int b(int x){return x*2;}int main(){Op f[2]={a,b};return f[1](6);}
