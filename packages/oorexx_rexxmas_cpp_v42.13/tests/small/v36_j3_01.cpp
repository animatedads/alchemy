 void f(int){std::cout<<"i";} void f(unsigned){std::cout<<"u";} void f(long){std::cout<<"l";} void f(double){std::cout<<"d";} void f(const char*){std::cout<<"c";} void f(bool){std::cout<<"b";} void f(std::nullptr_t){std::cout<<"n";}
int main(){ f(1); f(1u); f(1L); f('a'); f(true); f(1.5f); f(nullptr); f("s"); short s=1; f(s); return 0; }
