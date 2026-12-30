 #include <iterator>
int main(){ std::vector<int> v{1,2,3}; std::reverse_iterator<std::vector<int>::iterator> r = v.rbegin(); std::cout << *r << ' '; ++r; std::cout << *r << ' ' << (r == v.rend()) << ' ' << *r.base() << '\n'; return 0; }
