int main(){ std::vector<int> v{1,3,2}; std::sort(v.begin(),v.end(),std::greater{}); std::cout<<v[0]<<v[2]; return 0; }
