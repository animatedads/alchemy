 
int main(){ std::vector<int> v{3,1,2}; auto [mn,mx]=std::minmax_element(v.begin(),v.end()); std::cout<<*mn<<*mx; auto w=v; std::sort(w.begin(),w.end(),std::greater{}); std::cout<<w[0]<<(v<w)<<(v==w)<<(v!=w); std::array<int,3> a{1,2,3}; auto b=a; b[0]=9; std::cout<<a[0]<<(a<b); return 0; }
