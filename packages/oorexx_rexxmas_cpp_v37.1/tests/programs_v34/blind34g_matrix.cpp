#include <iostream>
#include <vector>
#include <iomanip>
#include <cassert>
template<typename T> class Matrix{
  size_t r,c; std::vector<T> d;
public:
  Matrix(size_t r,size_t c,T v=T{}):r(r),c(c),d(r*c,v){}
  T& operator()(size_t i,size_t j){return d[i*c+j];}
  const T& operator()(size_t i,size_t j)const{return d[i*c+j];}
  size_t rows()const{return r;} size_t cols()const{return c;}
  Matrix operator*(const Matrix& o)const{ assert(c==o.r); Matrix m(r,o.c); for(size_t i=0;i<r;++i)for(size_t j=0;j<o.c;++j)for(size_t k=0;k<c;++k) m(i,j)+=(*this)(i,k)*o(k,j); return m; }
  static Matrix identity(size_t n){ Matrix m(n,n); for(size_t i=0;i<n;++i) m(i,i)=1; return m; }
};
template<typename T> Matrix<T> power(Matrix<T> b,unsigned e){ auto r=Matrix<T>::identity(b.rows()); while(e){ if(e&1) r=r*b; b=b*b; e>>=1; } return r; }
int main(){
  Matrix<long long> f(2,2,1); f(1,1)=0;
  auto g=power(f,60); std::cout<<g(0,1)<<"\n";
  Matrix<double> m(2,3,0.5); m(1,2)=-2.25;
  for(size_t i=0;i<m.rows();++i){ for(size_t j=0;j<m.cols();++j) std::cout<<std::setw(8)<<std::fixed<<std::setprecision(3)<<m(i,j); std::cout<<"\n"; }
}
