 int f(std::string& s){return 1;} int f(const std::string& s){return 2;}
int main(){ std::string s="a"; const std::string c="b"; std::cout<<f(s)<<f(c)<<f("lit")<<f(s+c); return 0; }
