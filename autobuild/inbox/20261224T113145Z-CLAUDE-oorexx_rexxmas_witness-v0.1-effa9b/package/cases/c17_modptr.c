int f(int *p){return (*p)++;}int main(){int a[3]={1,2,3};int *p=a;int x=*p++;int y=*++p;return x*100+y*10+f(a)+a[0];}
