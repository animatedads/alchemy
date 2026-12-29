int main() { int a[3]={1,2,3}; int *p=a; p[1]=9; *(p+2)=6; return a[1]*10+a[2]; }
