 #include <vector>
int main(){ std::vector<std::string> v{"aa","b"}; auto it = v.begin(); std::cout << it->size() << (it + 1)->size() << it->substr(1) << '\n'; auto r = v.rbegin(); std::cout << r->size() << r->empty() << '\n'; return 0; }
