 int f(int& s){return 1;} int f(const int& s){return 2;} int f(long& s){return 3;}
int main(){ int x=1; const int y=2; long z=3; std::cout<<f(x)<<f(y)<<f(5)<<f(z); return 0; }
