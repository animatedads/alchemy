 #include <list>
int main(){ std::list<int> l{1,2,3}; std::list<int>::const_reverse_iterator it = l.crbegin(); ++it; std::cout << *it << '\n'; std::deque<int> d{4,5}; for (std::deque<int>::reverse_iterator r = d.rbegin(); r != d.rend(); r++) std::cout << *r; std::cout << '\n'; return 0; }
