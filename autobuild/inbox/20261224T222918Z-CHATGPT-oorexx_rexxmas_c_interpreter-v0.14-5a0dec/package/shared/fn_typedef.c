typedef int (*Op)(int); int add(int x){return x+1;} int main(){Op f=add;return f(2);}
