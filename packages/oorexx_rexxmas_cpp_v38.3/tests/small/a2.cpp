int main(){ int a[3]={9,4,5}; std::cout<<*std::max_element(a,a+3)<<(std::find(a,a+3,4)-a); return 0; }
