int main(){ std::vector<std::function<int(int)>> v; for(int k=1;k<4;k++) v.push_back([k](int x){ return x+k; }); int s=0; for(auto& f:v) s=f(s); std::cout<<s; return 0; }
