 #include <vector>
int main(){ std::vector<int> v{1,2,3,4}; std::vector<int>::reverse_iterator r = v.rbegin() + 1; std::cout << *r << r[1] << (v.rend() - r) << *(r.base()) << '\n'; auto b = r.base(); v.erase(b); std::cout << v.size() << v.back() << '\n'; return 0; }
