 template<class T> T m(T a,T b){ return a<b?b:a; } double m(double a,int b){ return a+b+100; }
int main(){ std::cout<<m(1,2)<<m(1.5,2)<<m<double>(1,2)<<m(std::string("a"),std::string("b")); return 0; }
