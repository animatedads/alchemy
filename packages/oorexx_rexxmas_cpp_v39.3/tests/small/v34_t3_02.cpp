 enum class Op{Add='+',Mul='*'};
int main(){ Op o=Op::Mul; std::variant<double,Op> t=o; std::cout<<t.index(); return 0; }
