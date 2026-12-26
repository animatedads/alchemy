int main(){ std::vector<int> v{3,1}; std::vector z(v.begin(),v.end()); std::cout<<z.size(); std::set s{3,1}; std::cout<<*s.begin(); std::vector y=v; std::cout<<y.back(); return 0; }
