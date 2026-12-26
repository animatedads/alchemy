 
int main(){ std::vector<int> v{1,2,3,4},w(4); std::partial_sum(v.begin(),v.end(),w.begin(),std::multiplies<int>()); for(int x:w) std::cout<<x<<' '; return 0; }
