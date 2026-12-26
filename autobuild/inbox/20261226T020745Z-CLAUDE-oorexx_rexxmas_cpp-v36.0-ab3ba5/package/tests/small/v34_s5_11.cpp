void f(int){ std::cout<<"i"; } void f(long){ std::cout<<"l"; } void f(double){ std::cout<<"d"; } void f(char){ std::cout<<"c"; } void f(const char*){ std::cout<<"p"; } void f(const std::string&){ std::cout<<"S"; } void f(std::nullptr_t){ std::cout<<"n"; }
int main(){ f(1); f(2L); f('c'); f(2.5f); f("s"); f(std::string("t")); f(nullptr); short s=1; f(s); f(true); return 0; }
