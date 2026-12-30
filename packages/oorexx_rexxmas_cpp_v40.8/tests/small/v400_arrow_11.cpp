 #include <vector>
int main(){ struct P { int n; int get() const { return n; } int size() const { return 7; } int first() const { return 8; } }; std::vector<P> v{{1}}; auto it = v.begin(); std::cout << it->size() << it->first() << '\n'; return 0; }
