int main(){ int b[2]={7,8}; auto a=std::make_unique<int[]>(4); std::copy(b,b+2,a.get()); std::cout<<a[0]<<a[1]; return 0; }
