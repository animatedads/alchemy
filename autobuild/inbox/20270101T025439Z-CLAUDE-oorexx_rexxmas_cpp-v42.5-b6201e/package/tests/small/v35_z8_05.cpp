 struct F{ int v; static const int N=6; struct Inner{ int k; }; static F make(int x){ return F{x}; } }; using Q=F;
int main(){ std::cout<<Q::make(2).v<<Q::N<<Q::Inner{3}.k; return 0; }
