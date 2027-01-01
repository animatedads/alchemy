 #include <vector>
int main(){ struct P { int n; int get() const { return n; } }; std::vector<P> v{{1},{2}}; auto it = v.begin(); std::cout << it->get() << it->n << '\n'; return 0; }
