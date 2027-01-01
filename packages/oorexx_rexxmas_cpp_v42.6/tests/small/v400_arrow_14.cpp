 struct P { int n; int val() const { return n; } void set(int x) { n = x; } };
int main(){ std::vector<P> v{{1},{2}}; for (auto it = v.begin(); it != v.end(); ++it) it->set(it->val() * 10); std::cout << v[0].n << v.rbegin()->val() << '\n'; std::list<P> l{{5}}; std::cout << l.begin()->val() << '\n'; const std::vector<P> c{{7}}; std::cout << c.begin()->val() << c.cbegin()->n << '\n'; return 0; }
