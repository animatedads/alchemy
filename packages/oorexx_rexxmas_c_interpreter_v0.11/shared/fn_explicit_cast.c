int a(int x){return x+3;}int main(){long (*f)(long)=(long (*)(long))a;int (*g)(int)=(int (*)(int))f;return g(5);}
