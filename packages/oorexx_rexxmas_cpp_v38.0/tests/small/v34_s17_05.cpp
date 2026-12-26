double f(int x){ return x/2; } int g(double x){ return x; } char h(int x){ return x; } unsigned char k(int x){ return x; } bool b(int x){ return x; } double l(float x){ return x; } int s(char c){ return c; } std::string c(const char* p){ return p; }
int main(){ std::cout<<f(3)<<" "<<g(3.7)<<" "<<h(65)<<" "<<k(300)<<" "<<b(5)<<" "<<l(1)/2<<" "<<s('x')<<" "<<c("q").size(); return 0; }
