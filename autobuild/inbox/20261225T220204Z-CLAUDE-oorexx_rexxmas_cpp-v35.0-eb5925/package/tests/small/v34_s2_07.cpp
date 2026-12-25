int main(){ decltype(1.5) d=1; std::cout<<d/2; int x=4; decltype(x) y=x; y=5; decltype(auto) z=y; std::cout<<x<<y<<z; return 0; }
