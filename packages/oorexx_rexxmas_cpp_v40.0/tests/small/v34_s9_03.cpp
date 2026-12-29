template<int N> struct F{ std::array<int,N> a{}; int get(){ return a.size(); } };
int main(){ enum{ L=3 }; std::array<int,L> a{1,2,3}; int s=0; for(auto x:a) s+=x; std::cout<<s; F<L> f; std::cout<<f.get(); return 0; }
