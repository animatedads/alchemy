struct P{int x,y;}; std::ostream& operator<<(std::ostream& o,const P& p){ return o<<"("<<p.x<<","<<p.y<<")"; } std::istream& operator>>(std::istream& i,P& p){ return i>>p.x>>p.y; }
int main(){ P p{1,2}; std::ostringstream o; o<<p<<std::setw(3)<<p.x; std::cout<<o.str()<<p<<"\n"; std::istringstream i("5 6"); i>>p; std::cout<<p; return 0; }
