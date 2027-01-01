int main(){ int x=5; int o=std::exchange(x,2.7); std::cout<<o<<x; double d=1; std::exchange(d,3); std::cout<<d/2; return 0; }
