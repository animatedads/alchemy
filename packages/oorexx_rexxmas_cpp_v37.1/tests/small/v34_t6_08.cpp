 int f(std::vector<int>& s){return 1;} int f(const std::vector<int>& s){return 2;}
int main(){ std::vector<int> v{1}; const std::vector<int> c{2}; std::cout<<f(v)<<f(c)<<f(std::vector<int>{3}); return 0; }
