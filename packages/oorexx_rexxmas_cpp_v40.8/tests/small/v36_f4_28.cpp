 
int main(){ std::vector<int> v{1,2,3,4},w(4); std::transform_inclusive_scan(v.begin(),v.end(),w.begin(),std::plus<>(),[](int x){return x*x;}); for(int x:w) std::cout<<x<<' '; std::transform_exclusive_scan(v.begin(),v.end(),w.begin(),1,std::plus<>(),[](int x){return x*x;}); for(int x:w) std::cout<<x<<' '; return 0; }
