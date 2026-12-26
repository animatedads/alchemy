struct P{ int x,y; };
int main(){ int n=0; auto f=[&]{ return ++n; }; P p{f(),f()}; std::cout<<p.x<<p.y; P q={f()}; std::cout<<q.x<<q.y; P r; r={9,f()}; std::cout<<r.x<<r.y; r={}; std::cout<<r.x; return 0; }
