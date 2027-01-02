 struct M{ int c; friend bool operator<(const M& a,const M& b){ return a.c<b.c; } }; struct A{ M p{1}; M t() const { return p; } explicit operator bool() const { return !(t()<M{}); } };
int main(){ A a; std::cout<<(a?"ok":"red")<<(a?1:2); if(!a) std::cout<<"n"; return 0; }
