 template<class T> struct W{ T v; explicit W(T x):v(x){} static W make(T x){ return W(x*10); } friend W add(W a,W b){ return make(a.v+b.v); } };
int main(){ std::cout<<add(W<int>(2),W<int>(3)).v; return 0; }
