#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
template<int R,int C> struct Mat{ double a[R][C]{}; double& operator()(int r,int c){ return a[r][c]; } double operator()(int r,int c) const { return a[r][c]; } static Mat identity(){ Mat m; for(int i=0;i<R;i++) m(i,i)=1; return m; } template<int K> Mat<R,K> operator*(const Mat<C,K>& o) const { Mat<R,K> m; for(int i=0;i<R;i++) for(int j=0;j<K;j++) for(int k=0;k<C;k++) m(i,j)+=a[i][k]*o(k,j); return m; } };
int main(){ Mat<2,3> a; Mat<3,2> b; for(int i=0;i<2;i++) for(int j=0;j<3;j++){ a(i,j)=i*3+j; b(j,i)=i-j; } auto c=a*b; for(int i=0;i<2;i++) for(int j=0;j<2;j++) std::cout<<c(i,j)<<" "; auto d=Mat<2,2>::identity()*c; std::cout<<(d(1,1)==c(1,1))<<sizeof(d)<<"\n"; }
