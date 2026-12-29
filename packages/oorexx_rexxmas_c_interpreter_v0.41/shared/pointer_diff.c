int main() { int a[3]={1,2,3}; int *p=a; int *q=p+3; return (q-p)*10+(p==a); }
