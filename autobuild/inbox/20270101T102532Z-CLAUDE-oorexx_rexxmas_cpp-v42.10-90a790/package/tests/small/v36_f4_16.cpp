 
int main(){ std::vector<int> v{1,2,3,4},w; std::remove_copy(v.begin(),v.end(),std::back_inserter(w),2); std::remove_copy_if(v.begin(),v.end(),std::back_inserter(w),[](int x){return x>2;}); for(int x:w) std::cout<<x; return 0; }
