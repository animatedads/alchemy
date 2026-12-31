 #include <deque>
int main(){ std::deque<std::string> d{"ab","c"}; std::cout << d.begin()->size() << d.rbegin()->size() << (--d.end())->size() << '\n'; std::array<std::string,2> a{"p","qq"}; std::cout << a.begin()->size() << (a.end() - 1)->size() << '\n'; std::unordered_map<int,std::vector<int>> u{{1,{1,2,3}}}; std::cout << u.begin()->second.size() << '\n'; return 0; }
