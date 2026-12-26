 int f(int x){ if(x > 0) return 1; else return 2; } std::vector<int> g(){ return {1, 2, 3}; } std::pair<int, std::string> h(){ return {4, "s"}; } std::array<int, 2> k(){ return {5, 6}; } void v(){ return; } void w(){ return v(); }
int main(){ std::cout<<f(1)<<f(-1)<<g().size()<<h().first<<k()[1]; v(); return 0; }
