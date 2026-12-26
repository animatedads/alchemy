 namespace ns{struct S{int n;}; void swap(S& a,S& b){ std::cout<<"u"; std::swap(a.n,b.n); }}
int main(){ int f=0; ns::S a{1},b{2}; swap(a,b); std::cout<<a.n<<b.n; std::vector<ns::S> v{{3},{1}}; std::swap(v[0],v[1]); std::cout<<v[0].n; return 0; }
