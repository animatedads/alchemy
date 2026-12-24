int g(int*a,int n){ return n?*a+g(a+1,n-1):0;} int main(){ int a[4]={1,2,3,4}; const int k=2; int i; for(i=0;i<k;i++) a[i]<<=1; return g(a,4); }
