#include <iostream>
#include <vector>
class Mat{ std::vector<std::vector<int>> m; public: Mat(int r,int c,int v=0):m(r,std::vector<int>(c,v)){} std::vector<int>& operator[](int i){ return m[i]; } const std::vector<int>& operator[](int i) const { return m[i]; } int rows() const { return m.size(); } int cols() const { return m[0].size(); }
 friend Mat operator*(const Mat& a,const Mat& b){ Mat r(a.rows(),b.cols()); for(int i=0;i<a.rows();i++) for(int j=0;j<b.cols();j++) for(int k=0;k<a.cols();k++) r[i][j]+=a[i][k]*b[k][j]; return r; } };
int main(){ Mat a(2,2,1); a[0][1]=2; Mat p=a; for(int i=0;i<3;i++) p=p*a; for(int i=0;i<2;i++){ for(int j=0;j<2;j++) std::cout<<p[i][j]<<" "; } std::cout<<"\n"; return 0; }
