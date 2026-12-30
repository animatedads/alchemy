 auto f(int x){ return std::array{x,x+1}; }
int main(){ auto b=std::array{1,2,3}; std::cout<<b.size(); auto c=f(3); std::cout<<c[1]; return 0; }
