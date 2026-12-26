#include <string.h>
int a(int x){return x+3;}int main(){int (*f)(int)=a;int (*g)(int);memcpy(&g,&f,sizeof(f));return g(5);}
