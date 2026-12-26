 enum class Op{Add='+',Mul='*'};
int main(){ Op o=static_cast<Op>('*'); std::variant<double,Op> t=o; std::cout<<t.index(); return 0; }
