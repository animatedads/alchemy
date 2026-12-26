 enum class Op{Add='+',Mul='*'};
int main(){ std::stack<Op> s; s.push(Op::Mul); std::variant<double,Op> t=s.top(); std::cout<<t.index(); return 0; }
