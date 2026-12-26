 
int main(){ std::string const s="a"; std::string const& r=s; std::vector<int> const v{1}; std::cout<<r<<v[0]; for(auto const& x:v) std::cout<<x; return 0; }
