 template<int... N> constexpr int sum(){ return (N+...+0); } template<int F,int... R> int mx(){ int m=F; ((m=std::max(m,R)),...); return m; }
int main(){ std::cout<<sum<1,2,3>()<<sum<>()<<mx<4,9,2>(); return 0; }
