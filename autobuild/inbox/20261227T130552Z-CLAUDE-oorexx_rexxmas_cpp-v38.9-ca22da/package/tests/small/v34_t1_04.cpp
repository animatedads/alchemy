 enum class Op{Add='+',Mul='*'}; using Tok=std::variant<double,Op>;
int main(){ Tok t=static_cast<Op>('+'); std::cout<<t.index(); std::vector<Tok> v; Op o=static_cast<Op>('*'); v.push_back(o); std::stack<Op> s; s.push(o); v.push_back(s.top()); std::cout<<v[1].index(); return 0; }
