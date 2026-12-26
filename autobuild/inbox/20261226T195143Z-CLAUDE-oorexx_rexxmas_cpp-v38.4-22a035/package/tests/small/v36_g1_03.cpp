 template<class T> struct Q{ T v; template<class F> Q f(F g) && { v=g(v); return std::move(*this); } };
int main(){ std::cout<<Q<int>{3}.f([](int x){return x+1;}).f([](int x){return x*2;}).v; return 0; }
