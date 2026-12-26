 
int main(){ int x = 1; ; ; {} { ; } if(x) ; else ; for(int i = 0; i < 2; ++i); while(false); do ; while(false); x = 2, x++; (void)x; std::cout<<x; int a(3); int b{4}; int c = {5}; auto d = int(6); auto e = int{7}; int f = (8, 9); std::cout<<a<<b<<c<<d<<e<<f; return 0; }
