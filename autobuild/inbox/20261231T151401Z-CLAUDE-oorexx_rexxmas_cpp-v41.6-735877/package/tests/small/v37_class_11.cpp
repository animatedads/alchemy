 struct O{ struct I{ int v = 1; struct J{ int w = 2; }; }; enum E{ One, Two }; static const int K = 3; typedef long T; I mk(){ return I{4}; } };
int main(){ O o; O::I i; O::I::J j; std::cout<<i.v<<j.w<<o.mk().v<<O::E::Two<<O::K<<sizeof(O::T); O::T t = 5; std::cout<<t; auto loc = []{ struct L{ int q = 6; int g(){ return q; } }; return L().g(); }(); std::cout<<loc; return 0; }
