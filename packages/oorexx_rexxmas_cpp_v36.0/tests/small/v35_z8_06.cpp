 template<class T> struct F{ T v; static const int N=6; static F make(int x){ return F{x}; } }; using Q=F<int>;
int main(){ std::cout<<Q::make(2).v<<Q::N; return 0; }
