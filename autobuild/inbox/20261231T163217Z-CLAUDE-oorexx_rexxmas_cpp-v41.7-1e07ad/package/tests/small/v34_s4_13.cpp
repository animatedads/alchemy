struct V{ int x,y; auto operator<=>(const V&) const=default; };
int main(){ V a{1,2},b{1,3}; std::cout<<(a==b)<<(a!=b)<<(a<b)<<(a>=b); std::set<V> s{b,a}; std::cout<<s.begin()->y; std::vector<V> v{b,a}; std::sort(v.begin(),v.end()); std::cout<<v[0].y<<((a<=>b)<0)<<(std::max(a,b).y); return 0; }
