typedef int (*Op)(int);int a(long x){return x;}int main(){Op f=(Op)a;return f(1);}
