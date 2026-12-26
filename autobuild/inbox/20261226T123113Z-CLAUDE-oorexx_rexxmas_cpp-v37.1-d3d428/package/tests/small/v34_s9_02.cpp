struct R{ static constexpr int N=4; std::array<int,N> d{}; int sum(const std::array<int,N>& x){ int s=0; for(int v:x) s+=v; return s; } }; namespace ns{ const int M=6; using Z=std::array<char,M>; }
int main(){ constexpr int K=3; std::array<int,K> a{}; std::array<int,K+1> b{}; a[2]=1; std::cout<<a.size()<<b.size()<<R{}.d.size()<<R{}.sum({1,2,3,4})<<ns::Z{}.size(); return 0; }
