 struct P { int n; int val() const { return n; } };
int main(){ std::map<std::string, P> m{{"a",{1}},{"b",{2}}}; for (std::map<std::string, P>::const_iterator it = m.begin(); it != m.end(); ++it) std::cout << it->first << it->second.val(); auto lb = m.lower_bound("b"); std::cout << lb->second.val() << m.rbegin()->second.val() << m.at("a").val() << '\n'; return 0; }
