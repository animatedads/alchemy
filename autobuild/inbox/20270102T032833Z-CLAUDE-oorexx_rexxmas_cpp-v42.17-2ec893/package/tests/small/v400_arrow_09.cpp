 #include <vector>
int main(){ struct P { int n; int val() const { return n; } }; std::vector<P> v{{1},{2}}; auto it = v.begin(); std::cout << it->val() << '\n'; return 0; }
