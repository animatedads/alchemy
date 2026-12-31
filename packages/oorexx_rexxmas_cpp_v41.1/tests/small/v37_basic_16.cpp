 thread_local int k = 7; int g(){ return ++k; }
int main(){ thread_local int t = 1; static thread_local int u = 2; ++t; std::cout<<t<<u<<g(); return 0; }
