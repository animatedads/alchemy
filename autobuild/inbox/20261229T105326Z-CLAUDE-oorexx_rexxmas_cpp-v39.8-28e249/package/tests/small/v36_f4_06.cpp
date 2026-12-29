 
int main(){ std::vector<int> v{1,2,3,4},w(4); std::exclusive_scan(v.begin(),v.end(),w.begin(),5); for(int x:w) std::cout<<x<<' '; return 0; }
