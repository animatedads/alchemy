 struct V{ int x=0; }; template<class A,class B> struct Two{ const A& p; const B& q; Two(const A& a,const B& b):p(a),q(b){} }; template<class A,class B> Two<A,B> mk(const A& a,const B& b){ return {a,b}; }
int main(){ V a; a.x=3; auto b=mk(a,a); std::cout<<b.p.x; return 0; }
