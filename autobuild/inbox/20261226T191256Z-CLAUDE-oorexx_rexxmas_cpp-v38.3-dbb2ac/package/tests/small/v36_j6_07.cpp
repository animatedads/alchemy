 
int main(){ std::vector<int> v{1,2,3,4,5,6}; v.erase(v.begin()+1,v.begin()+3); v.insert(v.begin(),{7,8}); v.insert(v.end(),2,9); for(int x:v) std::cout<<x; std::cout<<v.size()<<v.front()<<v.back(); v.assign(3,1); std::cout<<v.size(); v.swap(v); std::vector<int>().swap(v); std::cout<<v.empty(); return 0; }
