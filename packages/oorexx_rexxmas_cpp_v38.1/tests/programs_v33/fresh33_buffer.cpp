#include <iostream>
#include <algorithm>
class Buffer{ int* d; int n; public: explicit Buffer(int k):d(new int[k]),n(k){ for(int i=0;i<n;i++) d[i]=i*i; std::cout<<"new"<<n<<" "; }
 Buffer(const Buffer& o):d(new int[o.n]),n(o.n){ for(int i=0;i<n;i++) d[i]=o.d[i]; std::cout<<"copy "; }
 Buffer(Buffer&& o) noexcept:d(o.d),n(o.n){ o.d=nullptr; o.n=0; std::cout<<"move "; }
 Buffer& operator=(Buffer o){ std::swap(d,o.d); std::swap(n,o.n); std::cout<<"assign "; return *this; }
 ~Buffer(){ std::cout<<"free"<<n<<" "; delete[] d; }
 int size() const { return n; } int& operator[](int i){ return d[i]; } };
Buffer make(int k){ Buffer b(k); b[0]=7; return b; }
int main(){ Buffer a(3); Buffer b=make(4); a=b; std::cout<<a[0]<<a.size()<<" "; b=make(2); std::cout<<b[1]<<" "; Buffer c(std::move(a)); std::cout<<a.size()<<c.size()<<"\n"; return 0; }
