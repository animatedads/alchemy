 
int main(){ std::vector<int> v{1,2,3,4},w; std::replace_copy(v.begin(),v.end(),std::back_inserter(w),2,5); std::unique_copy(v.begin(),v.end(),std::back_inserter(w)); std::reverse_copy(v.begin(),v.end(),std::back_inserter(w)); std::rotate_copy(v.begin(),v.begin()+1,v.end(),std::back_inserter(w)); for(int x:w) std::cout<<x; return 0; }
