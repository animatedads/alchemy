int main(){ std::set<std::string> d{"a","b"}; auto it = d.lower_bound("b"); std::cout << it->c_str() << ' ' << *it; return 0; }
