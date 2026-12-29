 struct M{ int c; explicit M(int x=0):c(x){} friend bool operator<(const M& a,const M& b){ return a.c<b.c; } }; struct A{ int n=0; A& operator<<(std::pair<int,M> e){ n+=e.second.c; return *this; } };
int main(){ A a; a<<std::pair{1,M(2)}; std::cout<<a.n; return 0; }
