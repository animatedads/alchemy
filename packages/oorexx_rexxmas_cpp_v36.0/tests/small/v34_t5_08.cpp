int main(){ std::vector<int> v{1,3,2}; std::sort(v.begin(),v.end(),std::less{}); std::cout<<v[0]<<v[2]; std::cout<<std::plus{}(1,2)<<std::ranges::less{}(1,2); return 0; }
