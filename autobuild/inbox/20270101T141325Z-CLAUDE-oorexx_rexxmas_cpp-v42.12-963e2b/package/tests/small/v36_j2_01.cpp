 struct S{ static constexpr char t[]="hey"; static constexpr int n[]={4,5,6}; }; template<char... C> struct Q{ static constexpr char t[]={C...,0}; };
int main(){ std::cout<<S::t<<S::n[2]<<sizeof(S::t)<<sizeof(S::n)/sizeof(int); for(int x:S::n) std::cout<<x; std::cout<<Q<'a','b'>::t; return 0; }
