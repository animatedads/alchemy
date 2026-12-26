 struct Temp{ double v; explicit Temp(double x):v(x){} operator double() const { return v; } }; struct Str{ std::string s; Str(const char* p):s(p){} }; int len(const Str& s){ return s.s.size(); }
int main(){ Temp t(36.6); double d=t; int i=t; if(t) std::cout<<"y"; std::cout<<d<<i<<t+1<<static_cast<int>(t); Str s="ab"; std::cout<<len(s)<<len("abc"); return 0; }
