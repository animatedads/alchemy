 
int main(){ std::vector<int> v{1,2,3,4}; int c=0; std::for_each_n(v.begin(),2,[&](int x){c+=x;}); std::generate(v.begin(),v.end(),[&]{return ++c;}); std::generate_n(v.begin(),1,[&]{return 0;}); std::fill_n(v.begin()+1,1,6); for(int x:v) std::cout<<x<<' '; return 0; }
