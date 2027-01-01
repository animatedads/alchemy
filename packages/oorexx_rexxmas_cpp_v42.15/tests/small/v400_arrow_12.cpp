 struct P { int n; int val() const { return n; } };
int main(){ std::vector<P> v{{1},{2}}; auto it = v.begin(); std::cout << it->val() << '\n'; return 0; }
