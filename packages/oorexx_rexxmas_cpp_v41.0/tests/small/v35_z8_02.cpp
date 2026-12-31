 template<class T> struct F{ T r=0; F(T v):r(v){} friend bool operator==(const F& a,const F& b){ return a.r==b.r; } }; using Q=F<int>;
int main(){ Q a=3; std::cout<<Q(4).r<<(a==Q(3)); return 0; }
