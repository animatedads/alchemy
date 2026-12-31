 struct P { int n; int val() const { return n; } };
int main(){ std::vector<P> v{{1},{2}}; std::vector<std::vector<P>::iterator> its{v.begin(), v.begin() + 1}; std::cout << its[1]->val() << (*its.begin())->val() << '\n'; auto pit = &v; std::cout << pit->begin()->val() << pit->back().val() << pit->size() << '\n'; return 0; }
