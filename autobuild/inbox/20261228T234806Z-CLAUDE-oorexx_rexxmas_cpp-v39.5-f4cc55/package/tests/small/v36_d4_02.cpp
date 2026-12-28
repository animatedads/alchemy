 struct P{ int x; int y=4; }; struct A{ std::vector<double> v; std::vector<std::vector<int>> w; std::string s; std::string t; std::unique_ptr<P> p; P q; P r; A(double d,const char* c):v{d},w(2,std::vector<int>(3)),s{c},t(c,1),p(new P{7}),q{8},r(q){} };
int main(){ A a(2.5,"z"); std::cout<<a.v[0]<<a.w.size()<<a.s<<a.t.size()<<a.p->x<<a.q.x<<a.r.x; return 0; }
