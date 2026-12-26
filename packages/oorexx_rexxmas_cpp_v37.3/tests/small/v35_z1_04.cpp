 struct F{ int v; F(int x):v(x){} static F make(int x){ return F(x*10); } F twice() const { return make(v*2); } friend F neg(F a){ return make(-a.v); } };
int main(){ std::cout<<F(3).twice().v<<' '<<neg(F(2)).v; return 0; }
