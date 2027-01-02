 struct P { int n; int val() const { return n; } };
int main(){ std::vector<P> v{{1},{2}}; auto it = v.begin(); std::cout << it->val() << it->n << (it + 1)->val() << v.rbegin()->val() << '\n'; for (auto i = v.begin(); i != v.end(); ++i) std::cout << i->val(); std::cout << '\n'; return 0; }
