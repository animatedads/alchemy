 
int main(){ struct L{ int v; int twice() const { return v * 2; } }; L l{4}; std::cout<<l.twice(); auto f = [](){ struct In{ int k = 9; }; return In{}.k; }; std::cout<<f(); enum Loc{P, Q}; Loc e = Q; std::cout<<e; return 0; }
