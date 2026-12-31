 
int main(){ std::vector<int> v{1,2,3,4}; std::copy_backward(v.begin(),v.begin()+3,v.end()); for(int x:v) std::cout<<x; std::move_backward(v.begin(),v.begin()+2,v.end()); for(int x:v) std::cout<<x; return 0; }
