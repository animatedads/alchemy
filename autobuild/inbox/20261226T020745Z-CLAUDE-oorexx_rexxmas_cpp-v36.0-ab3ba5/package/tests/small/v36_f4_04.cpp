 
int main(){ std::vector<int> v{1,2,3,4},w(4); std::adjacent_difference(v.begin(),v.end(),w.begin()); for(int x:w) std::cout<<x; return 0; }
