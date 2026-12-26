constexpr int N=2; using Mat=std::array<std::array<double,N>,N>;
int main(){ Mat m{{{1,2},{4,5}}}; std::cout<<m[0][1]; Mat q; q[0][0]=1; std::cout<<q[0][0]<<q.size(); return 0; }
