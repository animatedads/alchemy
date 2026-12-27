 int x; static int y; long z; struct W{ int a; } w; int* p; double d; bool b; std::string s;
int main(){ std::cout<<x<<y<<z<<w.a<<(p == nullptr)<<d<<b<<s.size(); return 0; }
