 struct P { int n; int val() const { return n; } };
int main(){ std::vector<P> v{{1},{2},{3}}; auto it = v.begin(); std::cout << std::next(it)->val() << std::prev(v.end())->val() << (it + 2)->n << (*it).val() << it[1].val() << (++it)->val() << (it++)->val() << it->val() << '\n'; return 0; }
