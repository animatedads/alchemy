 
int main(){ std::vector<int> v{1,2,3,4},w; std::copy_if(v.begin(),v.end(),std::back_inserter(w),[](int x){return x>2;}); std::copy_n(v.begin(),2,std::back_inserter(w)); std::replace(w.begin(),w.end(),3,7); std::replace_if(w.begin(),w.end(),[](int x){return x==1;},8); for(int x:w) std::cout<<x; return 0; }
