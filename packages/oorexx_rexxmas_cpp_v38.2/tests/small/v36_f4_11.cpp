 
int main(){ std::vector<int> v{3,1,2}; std::make_heap(v.begin(),v.end()); std::cout<<v[0]<<std::is_heap(v.begin(),v.end()); std::pop_heap(v.begin(),v.end()); std::cout<<v.back(); v.back()=9; std::push_heap(v.begin(),v.end()); std::cout<<v[0]; std::sort_heap(v.begin(),v.end()); for(int x:v) std::cout<<x; return 0; }
