 enum class Op{Add='+',Mul='*'};
int main(){ std::vector<Op> s; s.push_back(Op::Mul); std::vector<std::variant<double,Op>> t; t.push_back(s.back()); t.push_back(Op::Add); std::cout<<t[1].index(); return 0; }
