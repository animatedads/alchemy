 template<class...A> void call(A&...a){((a=9),...);} template<class...A> void c1(A&&...a){((a=a+1),...);} template<class...A> void c2(A&&...a){ c1(std::forward<A>(a)...); } template<class...A> void c3(std::string& o,const A&... a){ ((o+=a),...); }
int main(){ int x=1,y=2; call(x,y); std::cout<<x<<y; int p=1,q=2; c2(p,q,5); std::cout<<p<<q; std::string s="a"; c3(s,"b"); std::cout<<s; return 0; }
