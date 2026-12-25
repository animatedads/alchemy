#include <iostream>
#include <algorithm>
void qs(int* a,int lo,int hi){ if(lo>=hi) return; int p=a[(lo+hi)/2],i=lo,j=hi; while(i<=j){ while(a[i]<p) i++; while(a[j]>p) j--; if(i<=j){ int t=a[i]; a[i]=a[j]; a[j]=t; i++; j--; } } qs(a,lo,j); qs(a,i,hi); }
int main(){ int a[]={9,4,7,1,8,2,6}; int n=sizeof(a)/sizeof(*a); qs(a,0,n-1); for(int i=0;i<n;i++) std::cout<<a[i]; int b[2][3]={{1,2,3},{4,5,6}}; int s=0; for(auto& r:b) for(int x:r) s+=x; std::cout<<" "<<s<<" "<<*std::max_element(a,a+n)<<" "<<(std::find(a,a+n,7)-a)<<"\n"; return 0; }
