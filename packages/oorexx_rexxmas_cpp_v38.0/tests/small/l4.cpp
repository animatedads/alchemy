int main(){ std::vector<int> n{5,2,8,1}; std::sort(n.begin(),n.end(),std::greater<int>()); for(int x:n) std::cout<<x; std::cout<<std::any_of(n.begin(),n.end(),[](int x){ return x>7; }); return 0; }
