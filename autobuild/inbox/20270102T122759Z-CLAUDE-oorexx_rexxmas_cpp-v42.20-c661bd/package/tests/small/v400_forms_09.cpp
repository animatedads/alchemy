 #include <vector>
int main(){ std::vector<int> v{1,2,3}; std::vector<int>::reverse_iterator r = v.rbegin(); std::vector<int>::const_reverse_iterator e = v.crend(); for (; r != e; ++r) std::cout << *r; std::cout << '\n'; return 0; }
