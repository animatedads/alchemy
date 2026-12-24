int add(int x){return x+1;} int apply(int (*f)(int),int x){return f(x);}int main(){return apply(add,9);}
