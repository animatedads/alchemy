 struct F{int operator()(int x)const{return x+1;}};
int main(){ std::cout<<std::greater<int>{}(3,2)<<[](int x){return x;}(4)<<F{}(3)<<F()(4); return 0; }
