 struct M{ int c; friend bool operator<(const M& a,const M& b){ return a.c<b.c; } };
int main(){ M a{3},b{2}; std::cout<<std::max(a,b).c<<std::min(a,b).c<<std::max({a,b}).c; return 0; }
